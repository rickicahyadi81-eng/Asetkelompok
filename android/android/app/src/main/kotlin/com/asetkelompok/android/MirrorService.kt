package com.asetkelompok.android

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.util.DisplayMetrics
import android.view.WindowManager
import java.io.ByteArrayOutputStream

/**
 * Layanan foreground untuk fitur "Mirror ke TV".
 *
 * Android 10+ mewajibkan layanan foreground bertipe mediaProjection selama layar direkam, dan
 * Android 14+ mewajibkan layanan ini dimulai SETELAH pengguna menyetujui dialog rekam layar.
 *
 * Dua pemakaian:
 * - Mode video (WebRTC): layanan hanya menjadi syarat foreground; perekaman diurus flutter_webrtc.
 * - Mode gambar: layanan ini sendiri merekam layar ke ImageReader berukuran kecil (lebar maks. 720 px).
 *   Dart meminta satu gambar JPEG lewat [ambil] tiap 1-3 detik. Bila layar tidak berubah sejak
 *   gambar terakhir, [ambil] mengembalikan null sehingga HP tidak mengirim apa-apa (hemat kuota).
 */
class MirrorService : Service() {

    companion object {
        private const val CHANNEL_ID = "mirror_tv"
        private const val NOTIF_ID = 7301
        private const val EKSTRA_TANGKAP = "tangkap"
        private const val LEBAR_MAKS = 720

        /** Hasil dialog izin rekam layar; hanya boleh dipakai sekali (aturan Android 14). */
        var izinKode: Int = 0
        var izinData: Intent? = null

        @Volatile
        var aktif: MirrorService? = null
            private set

        /** true bila perekaman dihentikan dari sistem (mis. tombol berhenti di panel notifikasi). */
        @Volatile
        var dihentikanSistem: Boolean = false
            private set

        /** Mode video: hanya nyalakan layanan foreground. */
        fun mulai(context: Context) = jalankan(context, false)

        /** Mode gambar: nyalakan layanan lalu mulai merekam ke ImageReader. */
        fun mulaiTangkap(context: Context) = jalankan(context, true)

        private fun jalankan(context: Context, tangkap: Boolean) {
            dihentikanSistem = false
            val intent = Intent(context, MirrorService::class.java).putExtra(EKSTRA_TANGKAP, tangkap)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun berhenti(context: Context) {
            context.stopService(Intent(context, MirrorService::class.java))
        }
    }

    private val kunci = Any()
    private var proyeksi: MediaProjection? = null
    private var layarVirtual: VirtualDisplay? = null
    private var pembaca: ImageReader? = null
    private var utas: HandlerThread? = null
    private var terakhir: Image? = null
    private var adaBaru = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        buatChannel()
        val notif = buatNotifikasi()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
        } else {
            startForeground(NOTIF_ID, notif)
        }
        aktif = this
        if (intent?.getBooleanExtra(EKSTRA_TANGKAP, false) == true && proyeksi == null) {
            try {
                mulaiProyeksi()
            } catch (e: Exception) {
                dihentikanSistem = true
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    /** Aplikasi ditutup dari daftar aplikasi terbaru: tidak ada lagi yang mengirim gambar, jadi berhenti. */
    override fun onTaskRemoved(rootIntent: Intent?) {
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        lepas()
        if (aktif === this) aktif = null
        super.onDestroy()
    }

    private fun mulaiProyeksi() {
        val data = izinData ?: throw IllegalStateException("Izin rekam layar belum diberikan")
        izinData = null
        val manager = getSystemService(MediaProjectionManager::class.java)
        val p = manager.getMediaProjection(izinKode, data) ?: throw IllegalStateException("Rekam layar ditolak sistem")
        proyeksi = p

        val thread = HandlerThread("mirror-tangkap").also { it.start() }
        utas = thread
        val handler = Handler(thread.looper)

        // Android 14 mewajibkan callback didaftarkan sebelum createVirtualDisplay.
        p.registerCallback(object : MediaProjection.Callback() {
            override fun onStop() {
                dihentikanSistem = true
                Handler(Looper.getMainLooper()).post { stopSelf() }
            }
        }, handler)

        val (lebarLayar, tinggiLayar) = ukuranLayar()
        val lebar = minOf(LEBAR_MAKS, lebarLayar)
        val tinggi = (tinggiLayar.toLong() * lebar / lebarLayar).toInt().let { it - it % 2 }
        val dpi = resources.displayMetrics.densityDpi

        val reader = ImageReader.newInstance(lebar, tinggi, PixelFormat.RGBA_8888, 2)
        reader.setOnImageAvailableListener({ r ->
            // Simpan hanya bingkai terbaru. Tutup yang lama dulu agar ImageReader tidak kehabisan buffer.
            synchronized(kunci) {
                terakhir?.close()
                terakhir = null
            }
            val img = try { r.acquireLatestImage() } catch (e: IllegalStateException) { null } ?: return@setOnImageAvailableListener
            synchronized(kunci) {
                terakhir = img
                adaBaru = true
            }
        }, handler)
        pembaca = reader

        layarVirtual = p.createVirtualDisplay(
            "SI-ASET Mirror", lebar, tinggi, dpi,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, reader.surface, null, handler,
        )
    }

    /**
     * Ambil gambar layar terbaru sebagai JPEG. Null bila layar tidak berubah sejak pemanggilan terakhir.
     * Dipanggil dari utas latar (bukan UI). Ukuran dijaga di bawah [batasByte] dengan menurunkan kualitas.
     */
    fun ambil(lebarTarget: Int, kualitas: Int, batasByte: Int): ByteArray? {
        val bmp: Bitmap = synchronized(kunci) {
            if (!adaBaru) return null
            val img = terakhir ?: return null
            adaBaru = false
            keBitmap(img)
        }

        val kecil = if (lebarTarget in 1 until bmp.width) {
            val tinggi = (bmp.height.toLong() * lebarTarget / bmp.width).toInt()
            Bitmap.createScaledBitmap(bmp, lebarTarget, tinggi, true).also { bmp.recycle() }
        } else {
            bmp
        }

        var q = kualitas.coerceIn(20, 90)
        var hasil: ByteArray
        do {
            val keluaran = ByteArrayOutputStream(64 * 1024)
            kecil.compress(Bitmap.CompressFormat.JPEG, q, keluaran)
            hasil = keluaran.toByteArray()
            q -= 15
        } while (hasil.size > batasByte && q >= 20)
        kecil.recycle()
        return hasil
    }

    /** Salin isi Image RGBA ke Bitmap; baris pada buffer bisa lebih lebar dari gambar (row padding). */
    private fun keBitmap(img: Image): Bitmap {
        val plane = img.planes[0]
        val buffer = plane.buffer.apply { rewind() }
        val lebarBaris = plane.rowStride / plane.pixelStride
        val penuh = Bitmap.createBitmap(lebarBaris, img.height, Bitmap.Config.ARGB_8888)
        penuh.copyPixelsFromBuffer(buffer)
        if (lebarBaris == img.width) return penuh
        return Bitmap.createBitmap(penuh, 0, 0, img.width, img.height).also { penuh.recycle() }
    }

    private fun ukuranLayar(): Pair<Int, Int> {
        val wm = getSystemService(WindowManager::class.java)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val b = wm.currentWindowMetrics.bounds
            Pair(b.width(), b.height())
        } else {
            val m = DisplayMetrics()
            @Suppress("DEPRECATION")
            wm.defaultDisplay.getRealMetrics(m)
            Pair(m.widthPixels, m.heightPixels)
        }
    }

    private fun lepas() {
        try { layarVirtual?.release() } catch (_: Exception) {}
        layarVirtual = null
        synchronized(kunci) {
            terakhir?.close()
            terakhir = null
            adaBaru = false
        }
        try { pembaca?.close() } catch (_: Exception) {}
        pembaca = null
        try { proyeksi?.stop() } catch (_: Exception) {}
        proyeksi = null
        utas?.quitSafely()
        utas = null
    }

    private fun buatChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(CHANNEL_ID, "Mirror ke TV", NotificationManager.IMPORTANCE_LOW)
                channel.description = "Tampil selama layar HP disiarkan ke layar TV"
                manager.createNotificationChannel(channel)
            }
        }
    }

    private fun buatNotifikasi(): Notification {
        val buka = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        }
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this).setPriority(Notification.PRIORITY_LOW)
        }
        return builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Layar sedang tampil di TV")
            .setContentText("SI-ASET menyiarkan layar HP ini. Ketuk ikon LIVE di aplikasi untuk berhenti.")
            .setOngoing(true)
            .setContentIntent(buka)
            .build()
    }
}
