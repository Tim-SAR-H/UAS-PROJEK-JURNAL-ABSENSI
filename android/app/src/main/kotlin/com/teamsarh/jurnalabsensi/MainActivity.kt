package com.teamsarh.jurnalabsensi

import android.content.Context
import android.os.BatteryManager
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Platform Channel (Materi P10).
 * Dart memanggil method di channel yang sama, Kotlin menjalankan API native Android,
 * lalu mengirim hasilnya kembali lewat result.success / result.error.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "com.teamsarh.jurnalabsensi/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showToast" -> {
                        val message = call.argument<String>("message")
                        if (message.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "Pesan Toast kosong", null)
                        } else {
                            val isLong = call.argument<Boolean>("isLong") ?: false
                            val duration = if (isLong) Toast.LENGTH_LONG else Toast.LENGTH_SHORT
                            Toast.makeText(applicationContext, message, duration).show()
                            result.success(true)
                        }
                    }

                    "vibrate" -> {
                        val durationMs = (call.argument<Int>("durationMs") ?: 80).toLong()
                        result.success(vibrate(durationMs))
                    }

                    "getBatteryLevel" -> {
                        val level = getBatteryLevel()
                        if (level >= 0) {
                            result.success(level)
                        } else {
                            result.error("UNAVAILABLE", "Level baterai tidak tersedia", null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun vibrate(durationMs: Long): Boolean {
        val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            manager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) return false

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val effect = VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
            val attributes = VibrationAttributes.createForUsage(VibrationAttributes.USAGE_NOTIFICATION)
            vibrator.vibrate(effect, attributes)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(durationMs)
        }
        return true
    }

    private fun getBatteryLevel(): Int {
        val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        return batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
    }
}
