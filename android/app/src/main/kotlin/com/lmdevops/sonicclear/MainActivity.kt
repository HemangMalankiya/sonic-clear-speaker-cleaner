package com.lmdevops.sonicclear

import com.lmdevops.sonicclear.audio.DecibelMeterEngine
import com.lmdevops.sonicclear.audio.SonicAudioEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val audioControlChannel = "com.lmdevops.sonicclear/audio"
    private val audioEventsChannel = "com.lmdevops.sonicclear/audio_events"
    private val meterEventsChannel = "com.lmdevops.sonicclear/meter_events"

    private lateinit var audioEngine: SonicAudioEngine
    private lateinit var meterEngine: DecibelMeterEngine

    private var audioEventSink: EventChannel.EventSink? = null
    private var meterEventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        audioEngine = SonicAudioEngine(applicationContext)
        meterEngine = DecibelMeterEngine()

        audioEngine.setListener(object : SonicAudioEngine.TelemetryListener {
            override fun onUpdate(data: Map<String, Any>) {
                audioEventSink?.success(data)
            }

            override fun onComplete(mode: String, durationSeconds: Int) {
                audioEventSink?.success(
                    mapOf(
                        "event" to "completed",
                        "mode" to mode,
                        "durationSeconds" to durationSeconds,
                        "isPlaying" to false,
                        "progress" to 1.0,
                    ),
                )
            }
        })

        meterEngine.setListener(object : DecibelMeterEngine.MeterListener {
            override fun onReading(data: Map<String, Any>) {
                meterEventSink?.success(data)
            }

            override fun onError(message: String) {
                meterEventSink?.error("METER_ERROR", message, null)
            }
        })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, audioEventsChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    audioEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    audioEventSink = null
                }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, meterEventsChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    meterEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    meterEventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioControlChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVolumeStatus" -> result.success(audioEngine.getVolumeStatus())
                    "setOptimalVolume" -> result.success(audioEngine.setOptimalVolume())
                    "startSweepMode" -> {
                        val mode = call.argument<String>("mode") ?: "water_eject"
                        val duration = call.argument<Int>("durationSeconds") ?: 30
                        val target = call.argument<String>("outputTarget") ?: "bottom"
                        val vibrate = call.argument<Boolean>("vibrate") ?: true
                        audioEngine.startSweepMode(mode, duration, target, vibrate)
                        result.success(true)
                    }
                    "startManualTone" -> {
                        val freq = call.argument<Double>("frequency") ?: 440.0
                        val wave = call.argument<String>("waveform") ?: "sine"
                        val channel = call.argument<String>("channel") ?: "both"
                        val target = call.argument<String>("outputTarget") ?: "bottom"
                        val vibrate = call.argument<Boolean>("vibrate") ?: false
                        audioEngine.startManualTone(freq, wave, channel, target, vibrate)
                        result.success(true)
                    }
                    "updateManualParams" -> {
                        audioEngine.updateManualParams(
                            frequency = call.argument<Double>("frequency"),
                            wave = call.argument<String>("waveform"),
                            channel = call.argument<String>("channel"),
                            target = call.argument<String>("outputTarget"),
                            vibrate = call.argument<Boolean>("vibrate"),
                        )
                        result.success(true)
                    }
                    "startStereoTest" -> {
                        val channel = call.argument<String>("channel") ?: "left"
                        val freq = call.argument<Double>("frequency") ?: 440.0
                        audioEngine.startStereoTest(channel, freq)
                        result.success(true)
                    }
                    "stopAudio" -> {
                        audioEngine.stop()
                        result.success(true)
                    }
                    "startDecibelMeter" -> result.success(meterEngine.start())
                    "stopDecibelMeter" -> {
                        meterEngine.stop()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onPause() {
        super.onPause()
        meterEngine.stop()
    }

    override fun onDestroy() {
        audioEngine.stop()
        meterEngine.stop()
        super.onDestroy()
    }
}
