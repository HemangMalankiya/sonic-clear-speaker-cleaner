package com.lmdevops.sonicclear.audio

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.PI
import kotlin.math.asin
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

class SonicAudioEngine(private val context: Context) {

    interface TelemetryListener {
        fun onUpdate(data: Map<String, Any>)
        fun onComplete(mode: String, durationSeconds: Int)
    }

    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val mainHandler = Handler(Looper.getMainLooper())
    private val isRunning = AtomicBoolean(false)

    @Volatile private var targetFrequency = 165.0
    @Volatile private var currentFrequency = 165.0
    @Volatile private var waveform = "sine"
    @Volatile private var channelMode = "both" // both, left, right
    @Volatile private var outputTarget = "bottom" // bottom, top
    @Volatile private var vibrationEnabled = true

    private var workerThread: Thread? = null
    private var audioTrack: AudioTrack? = null
    private var focusRequest: AudioFocusRequest? = null
    private var previousAudioMode: Int = AudioManager.MODE_NORMAL
    private var listener: TelemetryListener? = null

    fun setListener(telemetryListener: TelemetryListener?) {
        this.listener = telemetryListener
    }

    fun getVolumeStatus(): Map<String, Any> {
        val current = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        val max = max(1, audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC))
        val percent = ((current.toDouble() / max.toDouble()) * 100.0).toInt()
        return mapOf(
            "current" to current,
            "max" to max,
            "percent" to percent,
            "isOptimal" to (percent >= 80),
        )
    }

    fun setOptimalVolume(): Boolean {
        return try {
            val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val target = max(1, (max * 0.9).toInt())
            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun updateManualParams(
        frequency: Double?,
        wave: String?,
        channel: String?,
        target: String?,
        vibrate: Boolean?,
    ) {
        if (frequency != null) {
            targetFrequency = frequency.coerceIn(20.0, 20000.0)
        }
        if (wave != null) {
            waveform = wave.lowercase()
        }
        if (channel != null) {
            channelMode = channel.lowercase()
        }
        if (target != null && target.lowercase() != outputTarget) {
            outputTarget = target.lowercase()
            if (isRunning.get()) {
                applyAudioRouting(outputTarget)
            }
        }
        if (vibrate != null) {
            vibrationEnabled = vibrate
            if (!vibrate) stopVibration()
        }
    }

    fun startManualTone(
        frequency: Double,
        wave: String,
        channel: String,
        target: String,
        vibrate: Boolean,
    ) {
        stop()
        targetFrequency = frequency.coerceIn(20.0, 20000.0)
        currentFrequency = targetFrequency
        waveform = wave.lowercase()
        channelMode = channel.lowercase()
        outputTarget = target.lowercase()
        vibrationEnabled = vibrate
        startSession(mode = "manual", durationSeconds = 0, isSweep = false)
    }

    fun startSweepMode(
        mode: String,
        durationSeconds: Int,
        target: String,
        vibrate: Boolean,
    ) {
        stop()
        outputTarget = target.lowercase()
        channelMode = "both"
        waveform = when (mode) {
            "dust_remove", "pocket_dust" -> "triangle"
            "earbuds_clean" -> "sine"
            else -> "sine"
        }
        vibrationEnabled = vibrate
        startSession(mode = mode, durationSeconds = max(5, durationSeconds), isSweep = true)
    }

    fun startStereoTest(channel: String, frequency: Double = 440.0) {
        stop()
        targetFrequency = frequency.coerceIn(100.0, 4000.0)
        currentFrequency = targetFrequency
        waveform = "sine"
        channelMode = channel.lowercase()
        outputTarget = "bottom"
        vibrationEnabled = false
        startSession(mode = "stereo_test", durationSeconds = 3, isSweep = true)
    }

    fun stop() {
        isRunning.set(false)
        stopVibration()
        try {
            workerThread?.join(350)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        }
        workerThread = null
        releaseAudioTrack()
        restoreAudioRouting()
        abandonAudioFocus()
    }

    private fun startSession(mode: String, durationSeconds: Int, isSweep: Boolean) {
        if (!isRunning.compareAndSet(false, true)) return

        previousAudioMode = audioManager.mode
        requestAudioFocus()
        applyAudioRouting(outputTarget)

        val sampleRate = 44100
        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_STEREO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        val bufferFrames = max(1024, minBuf / 4)
        val pcmBuffer = ShortArray(bufferFrames * 2)

        val usage = if (outputTarget == "top") {
            AudioAttributes.USAGE_VOICE_COMMUNICATION
        } else {
            AudioAttributes.USAGE_MEDIA
        }
        val contentType = if (outputTarget == "top") {
            AudioAttributes.CONTENT_TYPE_SPEECH
        } else {
            AudioAttributes.CONTENT_TYPE_MUSIC
        }

        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(usage)
                    .setContentType(contentType)
                    .build(),
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                    .build(),
            )
            .setBufferSizeInBytes(max(minBuf, pcmBuffer.size * 2))
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()

        audioTrack = track
        track.play()

        val startTimeMs = System.currentTimeMillis()
        var lastEmitMs = 0L
        var lastVibeMs = 0L
        var phase = 0.0
        var env = 0.0

        workerThread = Thread {
            try {
                while (isRunning.get()) {
                    val elapsedMs = System.currentTimeMillis() - startTimeMs
                    val elapsedSec = elapsedMs / 1000.0
                    val progress = if (durationSeconds > 0) {
                        min(1.0, elapsedSec / durationSeconds.toDouble())
                    } else {
                        0.0
                    }

                    var ampGate = 1.0
                    var activeWave = waveform

                    if (isSweep) {
                        val profile = evaluateSweepProfile(mode, elapsedSec, progress)
                        currentFrequency = profile.frequency
                        ampGate = profile.amplitude
                        activeWave = profile.waveform
                    } else {
                        // Smooth frequency glide for manual slider adjustments
                        currentFrequency += (targetFrequency - currentFrequency) * 0.18
                    }

                    val lGain = if (channelMode == "right") 0.0 else 1.0
                    val rGain = if (channelMode == "left") 0.0 else 1.0
                    val fadeOut = if (durationSeconds > 0 && durationSeconds - elapsedSec < 0.25) {
                        max(0.0, (durationSeconds - elapsedSec) / 0.25)
                    } else {
                        1.0
                    }

                    val phaseStep = (2.0 * PI * currentFrequency) / sampleRate
                    val peakScale = 0.78 * 32767.0

                    for (i in 0 until bufferFrames) {
                        env += (fadeOut - env) * 0.008
                        val rawSample = generateSample(phase, activeWave)
                        val scaled = rawSample * env * ampGate * peakScale
                        val left = (scaled * lGain).toInt().coerceIn(-32767, 32767).toShort()
                        val right = (scaled * rGain).toInt().coerceIn(-32767, 32767).toShort()
                        val idx = i * 2
                        pcmBuffer[idx] = left
                        pcmBuffer[idx + 1] = right

                        phase += phaseStep
                        if (phase >= 2.0 * PI) {
                            phase -= 2.0 * PI
                        }
                    }

                    track.write(pcmBuffer, 0, pcmBuffer.size)

                    val now = System.currentTimeMillis()
                    if (vibrationEnabled && ampGate > 0.45 && now - lastVibeMs > 280) {
                        pulseVibration(95)
                        lastVibeMs = now
                    }

                    if (now - lastEmitMs >= 80) {
                        lastEmitMs = now
                        val freqSnapshot = currentFrequency
                        val progressSnapshot = progress
                        val ampSnapshot = ampGate
                        val payload = mapOf(
                            "isPlaying" to true,
                            "mode" to mode,
                            "frequency" to freqSnapshot,
                            "progress" to progressSnapshot,
                            "elapsedSeconds" to elapsedSec,
                            "durationSeconds" to durationSeconds,
                            "amplitude" to ampSnapshot,
                            "channel" to channelMode,
                            "outputTarget" to outputTarget,
                        )
                        mainHandler.post { listener?.onUpdate(payload) }
                    }

                    if (durationSeconds > 0 && elapsedSec >= durationSeconds) {
                        isRunning.set(false)
                        mainHandler.post {
                            listener?.onComplete(mode, durationSeconds)
                        }
                        break
                    }
                }
            } catch (_: Throwable) {
                isRunning.set(false)
            } finally {
                stopVibration()
                releaseAudioTrack()
                restoreAudioRouting()
                abandonAudioFocus()
                mainHandler.post {
                    listener?.onUpdate(
                        mapOf(
                            "isPlaying" to false,
                            "mode" to mode,
                            "frequency" to currentFrequency,
                            "progress" to 0.0,
                            "elapsedSeconds" to 0.0,
                            "durationSeconds" to durationSeconds,
                            "amplitude" to 0.0,
                            "channel" to channelMode,
                            "outputTarget" to outputTarget,
                        ),
                    )
                }
            }
        }.apply {
            name = "SonicAudioEngineThread"
            priority = Thread.MAX_PRIORITY
            start()
        }
    }

    private data class SweepProfile(
        val frequency: Double,
        val amplitude: Double,
        val waveform: String,
    )

    private fun evaluateSweepProfile(mode: String, elapsedSec: Double, progress: Double): SweepProfile {
        return when (mode) {
            "water_eject" -> {
                // Iconic 165 Hz expulsion wave with micro-pulsing & surface-tension breaks
                val pulse = if ((elapsedSec * 2.2) % 1.0 < 0.78) 1.0 else 0.18
                val modulation = sin(elapsedSec * 1.4) * 14.0
                SweepProfile(165.0 + modulation, pulse, "sine")
            }

            "pool_drop" -> {
                // High-energy 150-220 Hz burst sweep for submerged water droplets
                val cycle = (elapsedSec % 4.0) / 4.0
                val freq = 148.0 + 72.0 * (0.5 - 0.5 * sin(cycle * 2.0 * PI))
                val pulse = if ((elapsedSec * 2.6) % 1.0 < 0.82) 1.0 else 0.15
                SweepProfile(freq, pulse, "sine")
            }

            "rain_splash" -> {
                // Gentle rapid 175 Hz raindrop shake pattern
                val pulse = if ((elapsedSec * 3.0) % 1.0 < 0.72) 0.95 else 0.20
                SweepProfile(175.0 + sin(elapsedSec * 2.0) * 10.0, pulse, "sine")
            }

            "dust_remove", "pocket_dust" -> {
                // Dual-stage 100 Hz - 800 Hz resonance sweep with triangle harmonics
                val cycle = (elapsedSec % 5.0) / 5.0
                val freq = 100.0 + 700.0 * cycle
                val pulse = if ((elapsedSec * 3.5) % 1.0 < 0.68) 0.92 else 0.25
                SweepProfile(freq, pulse, "triangle")
            }

            "deep_clean" -> {
                // Three-phase deep acoustic restoration
                when {
                    progress < 0.35 -> {
                        val sub = progress / 0.35
                        SweepProfile(130.0 + 90.0 * sub, 1.0, "sine")
                    }

                    progress < 0.75 -> {
                        val mid = (progress - 0.35) / 0.40
                        val pulse = if ((elapsedSec * 3.0) % 1.0 < 0.75) 0.95 else 0.22
                        SweepProfile(220.0 + 2180.0 * mid, pulse, "triangle")
                    }

                    else -> {
                        val pulse = if ((elapsedSec * 2.0) % 1.0 < 0.8) 1.0 else 0.15
                        SweepProfile(165.0, pulse, "sine")
                    }
                }
            }

            "ultra_clean" -> {
                // Rewarded 4-phase acoustic restore: sub-bass purge -> dust sweep -> clarity -> final eject
                when {
                    progress < 0.25 -> SweepProfile(85.0 + 110.0 * (progress / 0.25), 1.0, "sine")
                    progress < 0.55 -> {
                        val p = (progress - 0.25) / 0.30
                        val pulse = if ((elapsedSec * 3.2) % 1.0 < 0.76) 0.94 else 0.18
                        SweepProfile(180.0 + 1400.0 * p, pulse, "triangle")
                    }
                    progress < 0.80 -> {
                        val p = (progress - 0.55) / 0.25
                        SweepProfile(1600.0 + 2900.0 * p, 0.78, "sine")
                    }
                    else -> {
                        val pulse = if ((elapsedSec * 2.4) % 1.0 < 0.82) 1.0 else 0.16
                        SweepProfile(162.0 + sin(elapsedSec * 2.0) * 12.0, pulse, "sine")
                    }
                }
            }

            "earbuds_clean" -> {
                // Lower-amplitude safe sweep calibrated for earphones/earbuds
                val cycle = (elapsedSec % 6.0) / 6.0
                val freq = 200.0 + 1200.0 * cycle
                SweepProfile(freq, 0.55, "sine")
            }

            "stereo_test" -> {
                val env = if (progress < 0.1) progress / 0.1 else if (progress > 0.9) (1.0 - progress) / 0.1 else 1.0
                SweepProfile(targetFrequency, 0.75 * env.coerceIn(0.0, 1.0), "sine")
            }

            else -> SweepProfile(targetFrequency, 1.0, waveform)
        }
    }

    private fun generateSample(phase: Double, wave: String): Double {
        return when (wave) {
            "square" -> if (sin(phase) >= 0.0) 0.65 else -0.65
            "triangle" -> (2.0 / PI) * asin(sin(phase))
            "sawtooth" -> {
                val norm = (phase / (2.0 * PI)) % 1.0
                (2.0 * norm) - 1.0
            }
            else -> sin(phase)
        }
    }

    private fun applyAudioRouting(target: String) {
        try {
            if (target == "top") {
                audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val earpiece = audioManager.availableCommunicationDevices.firstOrNull {
                        it.type == AudioDeviceInfo.TYPE_BUILTIN_EARPIECE
                    }
                    if (earpiece != null) {
                        audioManager.setCommunicationDevice(earpiece)
                    }
                } else {
                    @Suppress("DEPRECATION")
                    audioManager.isSpeakerphoneOn = false
                }
            } else {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    audioManager.clearCommunicationDevice()
                } else {
                    @Suppress("DEPRECATION")
                    audioManager.isSpeakerphoneOn = true
                }
                audioManager.mode = AudioManager.MODE_NORMAL
            }
        } catch (_: Throwable) {
            // Safe fallback if OEM blocks routing call
        }
    }

    private fun restoreAudioRouting() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                audioManager.clearCommunicationDevice()
            } else {
                @Suppress("DEPRECATION")
                audioManager.isSpeakerphoneOn = false
            }
            audioManager.mode = previousAudioMode
        } catch (_: Throwable) {
            // Ignore cleanup errors
        }
    }

    private fun requestAudioFocus() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build(),
                    )
                    .setOnAudioFocusChangeListener { change ->
                        if (change == AudioManager.AUDIOFOCUS_LOSS ||
                            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
                        ) {
                            stop()
                        }
                    }
                    .build()
                focusRequest = request
                audioManager.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                audioManager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                )
            }
        } catch (_: Throwable) {
            // Proceed gracefully
        }
    }

    private fun abandonAudioFocus() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                focusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
                focusRequest = null
            }
        } catch (_: Throwable) {
            // Ignore
        }
    }

    private fun releaseAudioTrack() {
        try {
            audioTrack?.let { track ->
                if (track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                    track.pause()
                    track.flush()
                }
                track.stop()
                track.release()
            }
        } catch (_: Throwable) {
            // Ignore cleanup errors
        } finally {
            audioTrack = null
        }
    }

    private fun pulseVibration(durationMs: Long) {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                manager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            if (!vibrator.hasVibrator()) return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(
                    VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE),
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs)
            }
        } catch (_: Throwable) {
            // Ignore if vibration permission/hardware unavailable
        }
    }

    private fun stopVibration() {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                manager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            vibrator.cancel()
        } catch (_: Throwable) {
            // Ignore
        }
    }
}
