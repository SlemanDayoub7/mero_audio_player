package com.sleman.mero_audio_player

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.os.Build
import android.net.Uri
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.sleman.mero_audio_player/audio_trimmer"
    private val devicePerformanceChannelName =
        "com.sleman.mero_audio_player/device_performance"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            devicePerformanceChannelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getProfile" -> {
                    val activityManager =
                        getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    result.success(
                        mapOf(
                            "sdkInt" to Build.VERSION.SDK_INT,
                            "isLowRamDevice" to activityManager.isLowRamDevice,
                            "memoryClassMb" to activityManager.memoryClass,
                        ),
                    )
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSdkInt" -> result.success(Build.VERSION.SDK_INT)

                    "hasWriteSettings" -> {
                        result.success(ToneManagerHelper.isWriteSettingsGranted(applicationContext))
                    }

                    "openWriteSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            try {
                                val fallback = Intent(Settings.ACTION_SETTINGS).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(fallback)
                                result.success(true)
                            } catch (_: Exception) {
                                result.error("UNAVAILABLE", "Cannot open settings", null)
                            }
                        }
                    }

                    "analyzeWaveform" -> {
                        val inputPath = call.argument<String>("inputPath")
                        val buckets = call.argument<Int>("buckets") ?: 120
                        if (inputPath == null || !File(inputPath).exists()) {
                            result.error("FILE_NOT_FOUND", "Input file not found", null)
                        } else {
                            Thread {
                                try {
                                    val waveform = AudioTrimmer.analyzeWaveform(inputPath, buckets)
                                    runOnUiThread {
                                        result.success(
                                            mapOf(
                                                "peaks" to waveform.peaks,
                                                "durationMs" to waveform.durationMs,
                                            ),
                                        )
                                    }
                                } catch (e: Exception) {
                                    runOnUiThread {
                                        result.error(
                                            "ANALYZE_FAILED",
                                            e.message ?: "Failed to analyze audio",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }

                    "trimAudio" -> {
                        val inputPath = call.argument<String>("inputPath")
                        val startMs = (call.argument<Number>("startMs") ?: 0).toLong()
                        val endMs = (call.argument<Number>("endMs") ?: 0).toLong()
                        if (inputPath == null || !File(inputPath).exists()) {
                            result.error("INVALID_INPUT", "Input file not found", null)
                        } else if (endMs <= startMs || startMs < 0L) {
                            result.error("INVALID_RANGE", "Invalid trim range", null)
                        } else {
                            Thread {
                                val outFile = File(
                                    cacheDir,
                                    "trim_${System.currentTimeMillis()}_${(1000..9999).random()}.wav",
                                )
                                try {
                                    val ok = AudioTrimmer.trimToWav(
                                        inputPath,
                                        outFile.absolutePath,
                                        startMs,
                                        endMs,
                                    )
                                    if (ok && outFile.exists() && outFile.length() > 44L) {
                                        runOnUiThread { result.success(outFile.absolutePath) }
                                    } else {
                                        outFile.delete()
                                        runOnUiThread {
                                            result.error(
                                                "TRIM_FAILED",
                                                "Trimming produced empty output",
                                                null,
                                            )
                                        }
                                    }
                                } catch (e: Exception) {
                                    outFile.delete()
                                    runOnUiThread {
                                        result.error(
                                            "TRIM_FAILED",
                                            e.message ?: "Failed to trim audio",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }

                    "saveToMusic" -> {
                        val inputPath = call.argument<String>("inputPath")
                        val fileName = call.argument<String>("fileName") ?: "MeroAudio.wav"
                        if (inputPath == null || !File(inputPath).exists()) {
                            result.error("INVALID_INPUT", "Trimmed file not found", null)
                        } else {
                            Thread {
                                try {
                                    val uri = ToneManagerHelper.saveToMusic(
                                        applicationContext,
                                        inputPath,
                                        fileName,
                                    )
                                    runOnUiThread {
                                        if (uri != null) {
                                            result.success(uri.toString())
                                        } else {
                                            result.error(
                                                "SAVE_FAILED",
                                                "Could not save audio to Music",
                                                null,
                                            )
                                        }
                                    }
                                } catch (e: Exception) {
                                    runOnUiThread {
                                        result.error(
                                            "SAVE_FAILED",
                                            e.message ?: "Could not save audio",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }

                    "setDefaultTone" -> {
                        val inputPath = call.argument<String>("inputPath")
                        val fileName = call.argument<String>("fileName") ?: "MeroAudio.wav"
                        val typeName = call.argument<String>("type") ?: "ringtone"
                        val toneType = when (typeName) {
                            "alarm" -> RingtoneManager.TYPE_ALARM
                            "notification" -> RingtoneManager.TYPE_NOTIFICATION
                            else -> RingtoneManager.TYPE_RINGTONE
                        }
                        if (inputPath == null || !File(inputPath).exists()) {
                            result.error("INVALID_INPUT", "Trimmed file not found", null)
                        } else if (!ToneManagerHelper.isWriteSettingsGranted(applicationContext)) {
                            result.error(
                                "NO_WRITE_SETTINGS",
                                "Write settings permission is required",
                                null,
                            )
                        } else {
                            Thread {
                                try {
                                    val ok = ToneManagerHelper.setDefaultTone(
                                        applicationContext,
                                        inputPath,
                                        fileName,
                                        toneType,
                                    )
                                    runOnUiThread {
                                        if (ok) {
                                            result.success(true)
                                        } else {
                                            result.error(
                                                "SET_TONE_FAILED",
                                                "Could not set default tone",
                                                null,
                                            )
                                        }
                                    }
                                } catch (e: SecurityException) {
                                    runOnUiThread {
                                        result.error(
                                            "NO_WRITE_SETTINGS",
                                            e.message ?: "Permission denied",
                                            null,
                                        )
                                    }
                                } catch (e: Exception) {
                                    runOnUiThread {
                                        result.error(
                                            "SET_TONE_FAILED",
                                            e.message ?: "Could not set default tone",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
