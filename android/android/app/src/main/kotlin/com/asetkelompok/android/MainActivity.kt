package com.asetkelompok.android

import android.app.Activity
import android.content.Intent
import android.media.projection.MediaProjectionConfig
import android.media.projection.MediaProjectionManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    companion object {
        private const val KODE_IZIN_LAYAR = 7302
    }

    private var hasilIzin: MethodChannel.Result? = null
    private val pekerja = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Saluran fitur Mirror ke TV: izin rekam layar, layanan foreground, dan ambil gambar layar.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "siaset/mirror").setMethodCallHandler { call, result ->
            when (call.method) {
                "mulaiLayanan" -> {
                    try {
                        MirrorService.mulai(applicationContext)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("LAYANAN_GAGAL", e.message, null)
                    }
                }
                "mintaIzinLayar" -> mintaIzinLayar(result)
                "mulaiTangkap" -> {
                    try {
                        MirrorService.mulaiTangkap(applicationContext)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("LAYANAN_GAGAL", e.message, null)
                    }
                }
                "ambilGambar" -> {
                    val lebar = call.argument<Int>("lebar") ?: 540
                    val kualitas = call.argument<Int>("kualitas") ?: 60
                    val batas = call.argument<Int>("batas") ?: 150 * 1024
                    // Kompres JPEG di utas latar agar UI tidak tersendat.
                    pekerja.execute {
                        val layanan = MirrorService.aktif
                        val jawab: () -> Unit = when {
                            MirrorService.dihentikanSistem -> { { result.error("BERHENTI", "Rekam layar dihentikan", null) } }
                            layanan == null -> { { result.success(null) } }
                            else -> try {
                                val jpeg = layanan.ambil(lebar, kualitas, batas)
                                ({ result.success(jpeg) })
                            } catch (e: Exception) {
                                ({ result.error("GAMBAR_GAGAL", e.message, null) })
                            }
                        }
                        runOnUiThread(jawab)
                    }
                }
                "hentikanLayanan" -> {
                    MirrorService.berhenti(applicationContext)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun mintaIzinLayar(result: MethodChannel.Result) {
        if (hasilIzin != null) {
            result.error("SIBUK", "Permintaan izin sedang berjalan", null)
            return
        }
        val manager = getSystemService(MediaProjectionManager::class.java)
        // Android 14+: paksa pilihan "seluruh layar" agar semua halaman aplikasi ikut tampil.
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            manager.createScreenCaptureIntent(MediaProjectionConfig.createConfigForDefaultDisplay())
        } else {
            manager.createScreenCaptureIntent()
        }
        hasilIzin = result
        @Suppress("DEPRECATION")
        startActivityForResult(intent, KODE_IZIN_LAYAR)
    }

    @Deprecated("Dipakai untuk hasil dialog izin rekam layar")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == KODE_IZIN_LAYAR) {
            val boleh = resultCode == Activity.RESULT_OK && data != null
            if (boleh) {
                MirrorService.izinKode = resultCode
                MirrorService.izinData = data
            }
            hasilIzin?.success(boleh)
            hasilIzin = null
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        pekerja.shutdown()
        super.onDestroy()
    }
}
