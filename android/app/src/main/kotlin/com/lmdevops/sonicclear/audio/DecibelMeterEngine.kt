package com.lmdevops.sonicclear.audio

import android.annotation.SuppressLint
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

class DecibelMeterEngine {

    interface MeterListener {
        fun onReading(data: Map<String, Any>)
        fun onError(message: String)
    }

    private val isRecording = AtomicBoolean(false)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var audioRecord: AudioRecord? = null
    private var recordThread: Thread? = null
    private var listener: MeterListener? = null

    fun setListener(meterListener: MeterListener?) {
        this.listener = meterListener
    }

    @SuppressLint("MissingPermission")
    fun start(): Boolean {
        if (isRecording.get()) return true

        val sampleRate = 44100
        val minBuf = AudioRecord.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        if (minBuf <= 0) {
            listener?.onError("AudioRecord buffer initialization failed")
            return false
        }

        val bufferSize = max(minBuf, 4096)
        return try {
            val recorder = AudioRecord(
                MediaRecorder.AudioSource.MIC,
                sampleRate,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                bufferSize,
            )
            if (recorder.state != AudioRecord.STATE_INITIALIZED) {
                recorder.release()
                listener?.onError("Microphone could not be initialized")
                return false
            }

            audioRecord = recorder
            isRecording.set(true)
            recorder.startRecording()

            val buffer = ShortArray(2048)
            var smoothedDb = 35.0
            var minDb = 120.0
            var maxDb = 0.0
            var sumDb = 0.0
            var sampleCount = 0

            recordThread = Thread {
                try {
                    while (isRecording.get()) {
                        val read = recorder.read(buffer, 0, buffer.size)
                        if (read > 0) {
                            var sumSq = 0.0
                            for (i in 0 until read) {
                                val v = buffer[i].toDouble()
                                sumSq += v * v
                            }
                            val rms = sqrt(sumSq / read.toDouble())
                            val dbfs = if (rms > 1.0) 20.0 * log10(rms / 32768.0) else -90.0
                            // Calibrated consumer smartphone SPL estimate (offset +90 dB)
                            val spl = (dbfs + 92.0).coerceIn(22.0, 118.0)
                            smoothedDb = smoothedDb * 0.72 + spl * 0.28
                            minDb = min(minDb, smoothedDb)
                            maxDb = max(maxDb, smoothedDb)
                            sumDb += smoothedDb
                            sampleCount++
                            val avgDb = sumDb / sampleCount

                            val payload = mapOf(
                                "db" to smoothedDb,
                                "min" to minDb,
                                "max" to maxDb,
                                "avg" to avgDb,
                                "isActive" to true,
                            )
                            mainHandler.post { listener?.onReading(payload) }
                        }
                    }
                } catch (t: Throwable) {
                    mainHandler.post { listener?.onError(t.message ?: "Meter read error") }
                } finally {
                    releaseRecorder()
                }
            }.apply {
                name = "DecibelMeterThread"
                start()
            }
            true
        } catch (se: SecurityException) {
            listener?.onError("Microphone permission not granted")
            false
        } catch (t: Throwable) {
            listener?.onError(t.message ?: "Failed to start microphone")
            false
        }
    }

    fun stop() {
        isRecording.set(false)
        try {
            recordThread?.join(300)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        }
        recordThread = null
        releaseRecorder()
    }

    private fun releaseRecorder() {
        try {
            audioRecord?.let { rec ->
                if (rec.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    rec.stop()
                }
                rec.release()
            }
        } catch (_: Throwable) {
            // Ignore cleanup errors
        } finally {
            audioRecord = null
        }
    }
}
