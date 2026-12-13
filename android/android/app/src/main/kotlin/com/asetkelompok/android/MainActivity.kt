package com.asetkelompok.android

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Saluran untuk fitur Mirror ke TV: menyalakan/mematikan layanan foreground rekam layar.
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
                "hentikanLayanan" -> {
                    MirrorService.berhenti(applicationContext)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
