package com.asetkelompok.android

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Layanan foreground untuk fitur "Mirror ke TV".
 *
 * Android 10+ mewajibkan layanan foreground bertipe mediaProjection selama layar direkam, dan
 * Android 14+ mewajibkan layanan ini dimulai SETELAH pengguna menyetujui dialog rekam layar.
 * Urutannya diatur dari Dart: izin rekam layar -> mulai layanan ini -> mulai siaran WebRTC.
 */
class MirrorService : Service() {

    companion object {
        private const val CHANNEL_ID = "mirror_tv"
        private const val NOTIF_ID = 7301

        fun mulai(context: Context) {
            val intent = Intent(context, MirrorService::class.java)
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

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        buatChannel()
        val notif = buatNotifikasi()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
        } else {
            startForeground(NOTIF_ID, notif)
        }
        return START_NOT_STICKY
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
            .setContentText("SI-ASET menyiarkan layar HP ini. Hentikan dari menu Profil → Mirror ke TV.")
            .setOngoing(true)
            .setContentIntent(buka)
            .build()
    }
}
