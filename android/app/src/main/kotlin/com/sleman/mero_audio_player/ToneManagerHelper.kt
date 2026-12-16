package com.sleman.mero_audio_player

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

object ToneManagerHelper {
    private const val MIME_WAV = "audio/wav"
    private const val APP_MUSIC_FOLDER = "MeroAudioPlayer"

    fun isWriteSettingsGranted(context: Context): Boolean {
        return Settings.System.canWrite(context)
    }

    fun saveToMusic(context: Context, sourcePath: String, fileName: String): Uri? {
        val safeName = ensureWavExtension(sanitizeFileName(fileName))
        return saveToMediaStore(
            context = context,
            sourcePath = sourcePath,
            fileName = safeName,
            relativePath = "${Environment.DIRECTORY_MUSIC}/$APP_MUSIC_FOLDER",
            isMusic = true,
            isRingtone = false,
            isAlarm = false,
            isNotification = false,
        )
    }

    fun setDefaultTone(
        context: Context,
        sourcePath: String,
        fileName: String,
        type: Int,
    ): Boolean {
        if (!Settings.System.canWrite(context)) return false

        val target = when (type) {
            RingtoneManager.TYPE_RINGTONE -> ToneTarget(
                Environment.DIRECTORY_RINGTONES,
                isRingtone = true,
                isAlarm = false,
                isNotification = false,
            )
            RingtoneManager.TYPE_ALARM -> ToneTarget(
                Environment.DIRECTORY_ALARMS,
                isRingtone = false,
                isAlarm = true,
                isNotification = false,
            )
            RingtoneManager.TYPE_NOTIFICATION -> ToneTarget(
                Environment.DIRECTORY_NOTIFICATIONS,
                isRingtone = false,
                isAlarm = false,
                isNotification = true,
            )
            else -> throw IllegalArgumentException("Unsupported tone type")
        }

        val safeName = ensureWavExtension(sanitizeFileName(fileName))
        var uri = saveToMediaStore(
            context = context,
            sourcePath = sourcePath,
            fileName = safeName,
            relativePath = target.directory,
            isMusic = false,
            isRingtone = target.isRingtone,
            isAlarm = target.isAlarm,
            isNotification = target.isNotification,
        )
        if (uri == null) {
            val suffixed = buildUniqueName(safeName)
            uri = saveToMediaStore(
                context = context,
                sourcePath = sourcePath,
                fileName = suffixed,
                relativePath = target.directory,
                isMusic = false,
                isRingtone = target.isRingtone,
                isAlarm = target.isAlarm,
                isNotification = target.isNotification,
            ) ?: return false
        }

        return try {
            RingtoneManager.setActualDefaultRingtoneUri(context, type, uri)
            val actual = RingtoneManager.getActualDefaultRingtoneUri(context, type)
            actual != null && (actual == uri || actual.toString() == uri.toString())
        } catch (_: SecurityException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    private data class ToneTarget(
        val directory: String,
        val isRingtone: Boolean,
        val isAlarm: Boolean,
        val isNotification: Boolean,
    )

    private fun saveToMediaStore(
        context: Context,
        sourcePath: String,
        fileName: String,
        relativePath: String,
        isMusic: Boolean,
        isRingtone: Boolean,
        isAlarm: Boolean,
        isNotification: Boolean,
    ): Uri? {
        val source = File(sourcePath)
        if (!source.exists() || source.length() <= 0L) return null

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveToMediaStoreModern(
                context = context,
                source = source,
                fileName = fileName,
                relativePath = relativePath,
                isMusic = isMusic,
                isRingtone = isRingtone,
                isAlarm = isAlarm,
                isNotification = isNotification,
            )
        } else {
            saveToMediaStoreLegacy(
                context = context,
                source = source,
                fileName = fileName,
                relativePath = relativePath,
                isMusic = isMusic,
                isRingtone = isRingtone,
                isAlarm = isAlarm,
                isNotification = isNotification,
            )
        }
    }

    private fun saveToMediaStoreModern(
        context: Context,
        source: File,
        fileName: String,
        relativePath: String,
        isMusic: Boolean,
        isRingtone: Boolean,
        isAlarm: Boolean,
        isNotification: Boolean,
    ): Uri? {
        val resolver = context.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.TITLE, fileName.substringBeforeLast('.'))
            put(MediaStore.MediaColumns.MIME_TYPE, MIME_WAV)
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
            put(MediaStore.Audio.Media.IS_MUSIC, if (isMusic) 1 else 0)
            put(MediaStore.Audio.Media.IS_RINGTONE, if (isRingtone) 1 else 0)
            put(MediaStore.Audio.Media.IS_ALARM, if (isAlarm) 1 else 0)
            put(MediaStore.Audio.Media.IS_NOTIFICATION, if (isNotification) 1 else 0)
        }
        val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val itemUri = resolver.insert(collection, values) ?: return null
        return try {
            val output = resolver.openOutputStream(itemUri) ?: run {
                resolver.delete(itemUri, null, null)
                return null
            }
            output.use { out ->
                source.inputStream().use { input ->
                    input.copyTo(out)
                }
            }
            val completed = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            resolver.update(itemUri, completed, null, null)
            itemUri
        } catch (_: Exception) {
            try {
                resolver.delete(itemUri, null, null)
            } catch (_: Exception) {
            }
            null
        }
    }

    @Suppress("DEPRECATION")
    private fun saveToMediaStoreLegacy(
        context: Context,
        source: File,
        fileName: String,
        relativePath: String,
        isMusic: Boolean,
        isRingtone: Boolean,
        isAlarm: Boolean,
        isNotification: Boolean,
    ): Uri? {
        return try {
            val targetDir = File(Environment.getExternalStorageDirectory(), relativePath)
            targetDir.mkdirs()
            val targetFile = File(targetDir, fileName)
            source.inputStream().use { input ->
                targetFile.outputStream().use { output ->
                    input.copyTo(output)
                }
            }

            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DATA, targetFile.absolutePath)
                put(MediaStore.MediaColumns.TITLE, fileName.substringBeforeLast('.'))
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, MIME_WAV)
                put(MediaStore.Audio.Media.IS_MUSIC, if (isMusic) 1 else 0)
                put(MediaStore.Audio.Media.IS_RINGTONE, if (isRingtone) 1 else 0)
                put(MediaStore.Audio.Media.IS_ALARM, if (isAlarm) 1 else 0)
                put(MediaStore.Audio.Media.IS_NOTIFICATION, if (isNotification) 1 else 0)
            }
            val inserted = resolver.insert(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values)
            if (inserted != null) return inserted

            var scannedUri: Uri? = null
            val latch = CountDownLatch(1)
            MediaScannerConnection.scanFile(
                context,
                arrayOf(targetFile.absolutePath),
                arrayOf(MIME_WAV),
            ) { _, uri ->
                scannedUri = uri
                latch.countDown()
            }
            latch.await(5, TimeUnit.SECONDS)
            scannedUri
        } catch (_: Exception) {
            null
        }
    }

    fun sanitizeFileName(rawName: String?): String {
        val cleaned = (rawName ?: "MeroAudio")
            .substringBeforeLast('.', rawName ?: "MeroAudio")
            .replace(Regex("[\\\\/:*?\"<>|\\r\\n\\t]"), "_")
            .trim()
            .trim('.')
            .take(60)
        return cleaned.ifEmpty { "MeroAudio" }
    }

    private fun ensureWavExtension(name: String): String {
        return if (name.endsWith(".wav", ignoreCase = true)) name else "$name.wav"
    }

    private fun buildUniqueName(name: String): String {
        val base = name.substringBeforeLast('.')
        val suffix = System.currentTimeMillis().toString().takeLast(5)
        return "${base}_$suffix.wav"
    }
}
