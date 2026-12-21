package com.omnipad.omnipad_mobile

import android.content.Context
import android.os.BatteryManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    companion object {
        private const val HAPTICS_CHANNEL = "com.omnipad.omnipad_mobile/haptics"
        private const val DEVICE_CHANNEL = "com.omnipad.omnipad_mobile/device"
    }

    private fun getVibrator(): Vibrator {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            manager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HAPTICS_CHANNEL)
            .setMethodCallHandler { call, result ->
                val vibrator = getVibrator()
                when (call.method) {
                    "getCapabilities" -> {
                        val hasAmplitude = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            vibrator.hasAmplitudeControl()
                        } else {
                            false
                        }
                        result.success(
                            mapOf(
                                "hasVibrator" to vibrator.hasVibrator(),
                                "hasAmplitudeControl" to hasAmplitude
                            )
                        )
                    }
                    "vibrateOneShot" -> {
                        val durationMs = (call.argument<Int>("durationMs") ?: 30).toLong()
                        val amplitude = (call.argument<Int>("amplitude") ?: 128).coerceIn(1, 255)
                        vibrateOneShot(vibrator, durationMs, amplitude)
                        result.success(null)
                    }
                    "vibrateWaveform" -> {
                        val timingsList = call.argument<List<Int>>("timings") ?: emptyList()
                        val amplitudesList = call.argument<List<Int>>("amplitudes") ?: emptyList()
                        val repeat = call.argument<Int>("repeat") ?: -1
                        if (timingsList.isNotEmpty() && timingsList.size == amplitudesList.size) {
                            val timings = timingsList.map { it.toLong() }.toLongArray()
                            val amplitudes = amplitudesList.map { it.coerceIn(0, 255) }.toIntArray()
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                vibrator.vibrate(VibrationEffect.createWaveform(timings, amplitudes, repeat))
                            } else {
                                @Suppress("DEPRECATION")
                                vibrator.vibrate(timings, repeat)
                            }
                        }
                        result.success(null)
                    }
                    "vibrateGameRumble" -> {
                        val largeMotor = (call.argument<Int>("largeMotor") ?: 0).coerceIn(0, 255)
                        val smallMotor = (call.argument<Int>("smallMotor") ?: 0).coerceIn(0, 255)
                        val durationMs = (call.argument<Int>("durationMs") ?: 120).coerceIn(20, 2000)

                        if (largeMotor == 0 && smallMotor == 0) {
                            vibrator.cancel()
                        } else {
                            // Blend dual-motor rumble into amplitude modulation.
                            val combined = ((largeMotor * 0.65) + (smallMotor * 0.35))
                                .roundToInt()
                                .coerceIn(1, 255)
                            vibrateOneShot(vibrator, durationMs.toLong(), combined)
                        }
                        result.success(null)
                    }
                    "cancel" -> {
                        vibrator.cancel()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getBatteryLevel") {
                    val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                    val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                    result.success(level.coerceIn(0, 100))
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun vibrateOneShot(vibrator: Vibrator, durationMs: Long, amplitude: Int) {
        if (!vibrator.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val safeAmp = if (vibrator.hasAmplitudeControl()) amplitude else VibrationEffect.DEFAULT_AMPLITUDE
            vibrator.vibrate(VibrationEffect.createOneShot(durationMs, safeAmp))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(durationMs)
        }
    }
}
