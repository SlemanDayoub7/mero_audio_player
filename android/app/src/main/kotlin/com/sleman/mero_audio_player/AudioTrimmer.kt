package com.sleman.mero_audio_player

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

object AudioTrimmer {
    private const val TIMEOUT_US = 10_000L

    data class DecodedInfo(
        val sampleRate: Int,
        val channels: Int,
        val durationUs: Long,
    )

    data class WaveformResult(
        val durationMs: Long,
        val peaks: List<Double>,
    )

    class AudioDecodeException(message: String) : Exception(message)

    /**
     * Decodes the audio track of [inputPath] and emits 16-bit little-endian PCM chunks
     * whose samples fall inside [rangeStartUs, rangeEndUs).
     *
     * Trimming is sample accurate: MediaExtractor may seek to a sync frame before the
     * requested range, so frames are filtered using their decoded presentation timestamps.
     */
    private fun decodePcm16(
        inputPath: String,
        rangeStartUs: Long,
        rangeEndUs: Long,
        onChunk: (pcm: ByteArray, firstFrameTimeUs: Long, sampleRate: Int, channels: Int) -> Unit,
    ): DecodedInfo {
        val extractor = MediaExtractor()
        var decoder: MediaCodec? = null
        try {
            extractor.setDataSource(inputPath)

            var trackIndex = -1
            var inputFormat: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(i)
                val mime = format.getString(MediaFormat.KEY_MIME)
                if (mime?.startsWith("audio/") == true) {
                    trackIndex = i
                    inputFormat = format
                    break
                }
            }
            if (trackIndex < 0 || inputFormat == null) {
                throw AudioDecodeException("No audio track found")
            }
            extractor.selectTrack(trackIndex)

            val mime = inputFormat.getString(MediaFormat.KEY_MIME)
                ?: throw AudioDecodeException("Audio MIME type is missing")
            val formatDurationUs =
                if (inputFormat.containsKey(MediaFormat.KEY_DURATION)) {
                    inputFormat.getLong(MediaFormat.KEY_DURATION)
                } else {
                    0L
                }

            var sampleRate = inputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = inputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var pcmEncoding = AudioFormat.ENCODING_PCM_16BIT

            val codec = MediaCodec.createDecoderByType(mime)
            codec.configure(inputFormat, null, null, 0)
            codec.start()
            decoder = codec

            val seekUs = max(0L, rangeStartUs)
            if (seekUs > 0L) {
                extractor.seekTo(seekUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            } else {
                extractor.seekTo(0L, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
            }

            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            var lastFrameEndUs = 0L
            var emptyPollsAfterInputDone = 0
            val isUnboundedRange = rangeEndUs == Long.MAX_VALUE

            while (!outputDone) {
                if (!inputDone) {
                    val inIndex = codec.dequeueInputBuffer(TIMEOUT_US)
                    if (inIndex >= 0) {
                        val inputBuffer = codec.getInputBuffer(inIndex)
                            ?: throw AudioDecodeException("Decoder input buffer unavailable")
                        inputBuffer.clear()
                        val sampleSize = extractor.readSampleData(inputBuffer, 0)
                        if (sampleSize < 0) {
                            codec.queueInputBuffer(
                                inIndex,
                                0,
                                0,
                                0L,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                            )
                            inputDone = true
                        } else {
                            val sampleTimeUs = extractor.sampleTime
                            if (!isUnboundedRange && sampleTimeUs >= rangeEndUs) {
                                codec.queueInputBuffer(
                                    inIndex,
                                    0,
                                    0,
                                    0L,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                                )
                                inputDone = true
                            } else {
                                codec.queueInputBuffer(inIndex, 0, sampleSize, sampleTimeUs, 0)
                                extractor.advance()
                            }
                        }
                    }
                }

                val outIndex = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)
                when {
                    outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val outputFormat = codec.outputFormat
                        if (outputFormat.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                            sampleRate = outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        }
                        if (outputFormat.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                            channels = outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        }
                        if (outputFormat.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                            pcmEncoding = outputFormat.getInteger(MediaFormat.KEY_PCM_ENCODING)
                        }
                    }
                    outIndex >= 0 -> {
                        try {
                            val bufferPtsUs = bufferInfo.presentationTimeUs
                            if (!isUnboundedRange && bufferPtsUs >= rangeEndUs) {
                                outputDone = true
                            } else if (bufferInfo.size > 0) {
                                val bytesPerSample =
                                    if (pcmEncoding == AudioFormat.ENCODING_PCM_FLOAT) 4 else 2
                                val bytesPerFrame = bytesPerSample * channels
                                if (bytesPerFrame > 0) {
                                    val frames = bufferInfo.size / bytesPerFrame
                                    if (frames > 0) {
                                        val framesToStart =
                                            ceil(
                                                (rangeStartUs - bufferPtsUs).toDouble() *
                                                    sampleRate / 1_000_000.0,
                                            ).toLong().coerceIn(0L, frames.toLong())
                                        val framesToEnd =
                                            ceil(
                                                (rangeEndUs - bufferPtsUs).toDouble() *
                                                    sampleRate / 1_000_000.0,
                                            ).toLong().coerceAtLeast(0L)
                                        val endFrame = min(frames.toLong(), framesToEnd)
                                        if (endFrame > framesToStart) {
                                            val firstFrameTimeUs =
                                                bufferPtsUs +
                                                    framesToStart * 1_000_000L / sampleRate
                                            val pcmBytes: ByteArray
                                            if (pcmEncoding == AudioFormat.ENCODING_PCM_FLOAT) {
                                                val outBuffer = codec.getOutputBuffer(outIndex)
                                                    ?: throw AudioDecodeException(
                                                        "Decoder output buffer unavailable",
                                                    )
                                                outBuffer.position(bufferInfo.offset)
                                                outBuffer.limit(bufferInfo.offset + bufferInfo.size)
                                                pcmBytes = floatBufferToPcm16(
                                                    outBuffer = outBuffer.slice(),
                                                    framesToStart = framesToStart.toInt(),
                                                    endFrame = endFrame.toInt(),
                                                    channels = channels,
                                                )
                                            } else {
                                                val outBuffer = codec.getOutputBuffer(outIndex)
                                                    ?: throw AudioDecodeException(
                                                        "Decoder output buffer unavailable",
                                                    )
                                                val byteStart =
                                                    bufferInfo.offset +
                                                        (framesToStart * bytesPerFrame).toInt()
                                                val byteCount =
                                                    ((endFrame - framesToStart) * bytesPerFrame).toInt()
                                                pcmBytes = ByteArray(byteCount)
                                                outBuffer.position(byteStart)
                                                outBuffer.get(pcmBytes, 0, byteCount)
                                            }
                                            if (pcmBytes.isNotEmpty()) {
                                                onChunk(pcmBytes, firstFrameTimeUs, sampleRate, channels)
                                                val chunkDurationUs =
                                                    (endFrame - framesToStart) * 1_000_000L /
                                                        sampleRate
                                                lastFrameEndUs = max(
                                                    lastFrameEndUs,
                                                    firstFrameTimeUs + chunkDurationUs,
                                                )
                                            }
                                        }
                                    }
                                }
                            }

                            if ((bufferInfo.flags and
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0
                            ) {
                                outputDone = true
                            }
                        } finally {
                            codec.releaseOutputBuffer(outIndex, false)
                        }
                    }
                    outIndex == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                        if (inputDone) {
                            emptyPollsAfterInputDone++
                            if (emptyPollsAfterInputDone > 500) {
                                outputDone = true
                            }
                        }
                    }
                }
            }

            val durationUs =
                when {
                    lastFrameEndUs > 0L -> max(formatDurationUs, lastFrameEndUs)
                    else -> formatDurationUs
                }
            return DecodedInfo(
                sampleRate = sampleRate,
                channels = channels,
                durationUs = durationUs,
            )
        } finally {
            try {
                extractor.release()
            } catch (_: Exception) {
            }
            try {
                decoder?.stop()
            } catch (_: Exception) {
            }
            try {
                decoder?.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun floatBufferToPcm16(
        outBuffer: ByteBuffer,
        framesToStart: Int,
        endFrame: Int,
        channels: Int,
    ): ByteArray {
        val floatView = outBuffer.order(ByteOrder.LITTLE_ENDIAN).asFloatBuffer()
        val startSample = framesToStart * channels
        val sampleCount = (endFrame - framesToStart) * channels
        floatView.position(startSample)
        val pcm = ByteArray(sampleCount * 2)
        val pcmView = ByteBuffer.wrap(pcm).order(ByteOrder.LITTLE_ENDIAN)
        for (i in 0 until sampleCount) {
            var value = floatView.get()
            if (value.isNaN()) value = 0f
            val clamped = value.coerceIn(-1f, 1f)
            pcmView.putShort((clamped * 32767f).toInt().toShort())
        }
        return pcm
    }

    fun trimToWav(
        inputPath: String,
        outputPath: String,
        startMs: Long,
        endMs: Long,
    ): Boolean {
        if (startMs < 0L || endMs <= startMs) {
            throw IllegalArgumentException("Invalid trim range")
        }
        val outFile = File(outputPath)
        outFile.parentFile?.mkdirs()
        var outputStream: FileOutputStream? = null
        try {
            val stream = FileOutputStream(outFile)
            outputStream = stream
            stream.write(ByteArray(44))
            var totalPcmBytes = 0L
            val info = decodePcm16(
                inputPath = inputPath,
                rangeStartUs = startMs * 1000L,
                rangeEndUs = endMs * 1000L,
            ) { pcm, _, _, _ ->
                stream.write(pcm)
                totalPcmBytes += pcm.size
            }
            stream.flush()
            stream.close()
            outputStream = null

            if (totalPcmBytes <= 0L) {
                outFile.delete()
                return false
            }
            writeWavHeader(
                file = outFile,
                pcmBytes = totalPcmBytes,
                sampleRate = info.sampleRate,
                channels = info.channels,
                bitsPerSample = 16,
            )
            return outFile.length() > 44L
        } catch (e: Exception) {
            try {
                outputStream?.close()
            } catch (_: Exception) {
            }
            outFile.delete()
            throw e
        }
    }

    private fun writeWavHeader(
        file: File,
        pcmBytes: Long,
        sampleRate: Int,
        channels: Int,
        bitsPerSample: Int,
    ) {
        val byteRate = sampleRate * channels * bitsPerSample / 8
        val blockAlign = channels * bitsPerSample / 8
        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        header.put("RIFF".toByteArray(Charsets.US_ASCII))
        header.putInt((36L + pcmBytes).coerceAtMost(Int.MAX_VALUE.toLong()).toInt())
        header.put("WAVE".toByteArray(Charsets.US_ASCII))
        header.put("fmt ".toByteArray(Charsets.US_ASCII))
        header.putInt(16)
        header.putShort(1)
        header.putShort(channels.toShort())
        header.putInt(sampleRate)
        header.putInt(byteRate)
        header.putShort(blockAlign.toShort())
        header.putShort(bitsPerSample.toShort())
        header.put("data".toByteArray(Charsets.US_ASCII))
        header.putInt(pcmBytes.coerceAtMost(Int.MAX_VALUE.toLong()).toInt())

        RandomAccessFile(file, "rw").use { raf ->
            raf.seek(0L)
            raf.write(header.array())
        }
    }

    fun analyzeWaveform(inputPath: String, bucketCount: Int): WaveformResult {
        val buckets = bucketCount.coerceIn(24, 400)
        val formatDurationMs = readDurationMs(inputPath)
        val windowUs =
            if (formatDurationMs > 0L) {
                max(20_000L, (formatDurationMs * 1000L) / (buckets * 4L))
            } else {
                50_000L
            }
        val windowPeaks = ArrayList<Float>()

        fun contribute(index: Int, value: Float) {
            if (index < 0) return
            if (index > 1_000_000) return
            while (windowPeaks.size <= index) {
                windowPeaks.add(0f)
            }
            if (value > windowPeaks[index]) {
                windowPeaks[index] = value
            }
        }

        val info = decodePcm16(
            inputPath = inputPath,
            rangeStartUs = 0L,
            rangeEndUs = Long.MAX_VALUE,
        ) { pcm, firstFrameTimeUs, sampleRate, channels ->
            val bytesPerFrame = channels * 2
            val frames = if (bytesPerFrame > 0) pcm.size / bytesPerFrame else 0
            if (frames > 0 && sampleRate > 0) {
                val samples = ByteBuffer.wrap(pcm)
                    .order(ByteOrder.LITTLE_ENDIAN)
                    .asShortBuffer()
                val stepUs = 1_000_000.0 / sampleRate
                val windowUsDouble = windowUs.toDouble()
                var timeUs = firstFrameTimeUs.toDouble()
                var sampleIndex = 0
                var currentWindow = max(0, (timeUs / windowUsDouble).toInt())
                var currentPeak = 0

                for (frame in 0 until frames) {
                    var framePeak = 0
                    for (c in 0 until channels) {
                        val sample = abs(samples.get(sampleIndex).toInt())
                        sampleIndex++
                        if (sample > framePeak) framePeak = sample
                    }
                    val windowIndex = max(0, (timeUs / windowUsDouble).toInt())
                    if (windowIndex != currentWindow) {
                        contribute(currentWindow, currentPeak / 32768f)
                        currentWindow = windowIndex
                        currentPeak = 0
                    }
                    if (framePeak > currentPeak) currentPeak = framePeak
                    timeUs += stepUs
                }
                contribute(currentWindow, currentPeak / 32768f)
            }
        }

        val windowCount = windowPeaks.size
        val rawPeaks = ArrayList<Double>(buckets)
        var globalMax = 0f
        if (windowCount == 0) {
            for (i in 0 until buckets) {
                rawPeaks.add(0.0)
            }
        } else {
            for (bucket in 0 until buckets) {
                val start = (bucket.toLong() * windowCount / buckets).toInt()
                val end = max(
                    start + 1,
                    ((bucket + 1).toLong() * windowCount / buckets).toInt(),
                ).coerceAtMost(windowCount)
                var peak = 0f
                for (i in start until end) {
                    val value = windowPeaks[i]
                    if (value > peak) peak = value
                }
                rawPeaks.add(peak.toDouble())
                if (peak > globalMax) globalMax = peak
            }
        }

        val peaks = ArrayList<Double>(buckets)
        if (globalMax <= 0f) {
            for (i in 0 until buckets) {
                peaks.add(0.15)
            }
        } else {
            for (value in rawPeaks) {
                val normalized = (value / globalMax) * 0.95 + 0.05
                peaks.add(normalized.coerceIn(0.05, 1.0))
            }
        }

        val durationUs =
            when {
                info.durationUs > 0L -> info.durationUs
                else -> formatDurationMs * 1000L
            }
        return WaveformResult(
            durationMs = durationUs / 1000L,
            peaks = peaks,
        )
    }

    private fun readDurationMs(inputPath: String): Long {
        val extractor = MediaExtractor()
        return try {
            extractor.setDataSource(inputPath)
            for (i in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(i)
                val mime = format.getString(MediaFormat.KEY_MIME)
                if (mime?.startsWith("audio/") == true) {
                    if (format.containsKey(MediaFormat.KEY_DURATION)) {
                        return format.getLong(MediaFormat.KEY_DURATION) / 1000L
                    }
                    break
                }
            }
            0L
        } catch (_: Exception) {
            0L
        } finally {
            try {
                extractor.release()
            } catch (_: Exception) {
            }
        }
    }
}
