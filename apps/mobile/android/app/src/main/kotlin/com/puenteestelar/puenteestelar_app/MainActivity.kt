package com.puenteestelar.puenteestelar_app

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val HAPTICS_CHANNEL = "puenteestelar/haptics"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HAPTICS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "vibrate" -> {
                    val timings = (call.argument<List<Number>>("timings") ?: emptyList())
                        .map { it.toLong() }
                        .toLongArray()
                    val amplitudes = (call.argument<List<Number>>("amplitudes") ?: emptyList())
                        .map { it.toInt().coerceIn(0, 255) }
                        .toIntArray()
                    triggerVibration(timings, amplitudes)
                    result.success(null)
                }
                "cancel" -> {
                    getVibrator()?.cancel()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private fun triggerVibration(timings: LongArray, amplitudes: IntArray) {
        val vibrator = getVibrator() ?: return
        if (!vibrator.hasVibrator() || timings.isEmpty()) return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val supportsAmplitude = vibrator.hasAmplitudeControl()
            if (timings.size == 1) {
                val amp = if (supportsAmplitude && amplitudes.isNotEmpty() && amplitudes[0] > 0) {
                    amplitudes[0]
                } else {
                    VibrationEffect.DEFAULT_AMPLITUDE
                }
                vibrator.vibrate(VibrationEffect.createOneShot(timings[0], amp))
            } else if (supportsAmplitude && amplitudes.size == timings.size) {
                vibrator.vibrate(VibrationEffect.createWaveform(timings, amplitudes, -1))
            } else {
                vibrator.vibrate(VibrationEffect.createWaveform(timings, -1))
            }
        } else {
            @Suppress("DEPRECATION")
            if (timings.size == 1) {
                vibrator.vibrate(timings[0])
            } else {
                vibrator.vibrate(timings, -1)
            }
        }
    }
}
