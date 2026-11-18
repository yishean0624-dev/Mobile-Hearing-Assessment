package com.example.mobile_hearing_app

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.Build
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/** Owns ambient capture and releases any temporary Bluetooth communication route. */
class AmbientMicrophone(context: Context, messenger: BinaryMessenger) : EventChannel.StreamHandler {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val generation = AtomicInteger(0)
    @Volatile private var recorder: AudioRecord? = null
    private val methods = MethodChannel(messenger, "mobile_hearing/ambient_microphone")
    private val events = EventChannel(messenger, "mobile_hearing/ambient_microphone/readings")

    init {
        events.setStreamHandler(this)
        methods.setMethodCallHandler { call, result ->
            when (call.method) {
                "inputs" -> try {
                    result.success(choices().map { choice ->
                        describe(choice.device) + mapOf("id" to choice.id)
                    })
                } catch (_: Exception) {
                    result.error("INPUTS", "Unable to list microphone inputs.", null)
                }
                "stop" -> {
                    stop()
                    // This acknowledgement waits until the old recorder is released.
                    worker.execute { main.post { result.success(null) } }
                }
                else -> result.notImplemented()
            }
        }
    }

    private data class Choice(val id: String, val device: AudioDeviceInfo, val bluetooth: Boolean)

    private fun isBluetooth(device: AudioDeviceInfo) = device.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
        device.type == AudioDeviceInfo.TYPE_BLE_HEADSET

    private fun address(device: AudioDeviceInfo) =
        if (Build.VERSION.SDK_INT >= 28) device.address else ""

    private fun physicalKey(device: AudioDeviceInfo): String {
        if (device.type == AudioDeviceInfo.TYPE_BUILTIN_MIC) return "phone"
        val transport = when (device.type) {
            AudioDeviceInfo.TYPE_USB_DEVICE, AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_USB_ACCESSORY -> "usb"
            else -> if (isBluetooth(device)) "bluetooth" else device.type.toString()
        }
        return "$transport:${address(device).ifEmpty { device.productName.toString() }}"
    }

    private fun choices(): List<Choice> {
        val sources = audio.getDevices(AudioManager.GET_DEVICES_INPUTS)
            .filter { !isBluetooth(it) && it.type != AudioDeviceInfo.TYPE_TELEPHONY &&
                it.type != AudioDeviceInfo.TYPE_REMOTE_SUBMIX && it.type != AudioDeviceInfo.TYPE_FM_TUNER }
            .map { Choice(it.id.toString(), it, false) }
        val headsets = if (Build.VERSION.SDK_INT >= 31) {
            audio.availableCommunicationDevices.filter { isBluetooth(it) }
                .map { Choice("bt:${it.id}", it, true) }
        } else emptyList()
        return (sources + headsets).distinctBy { physicalKey(it.device) }
    }

    private fun sameBluetoothDevice(source: AudioDeviceInfo, target: AudioDeviceInfo): Boolean {
        if (!isBluetooth(source)) return false
        val sourceAddress = address(source)
        val targetAddress = address(target)
        return if (sourceAddress.isNotEmpty() && targetAddress.isNotEmpty()) {
            sourceAddress == targetAddress
        } else source.productName.toString() == target.productName.toString()
    }

    private fun describe(device: AudioDeviceInfo): Map<String, Any> {
        val kind = when (device.type) {
            AudioDeviceInfo.TYPE_BUILTIN_MIC -> "Phone microphone"
            AudioDeviceInfo.TYPE_WIRED_HEADSET -> "Wired headset microphone"
            AudioDeviceInfo.TYPE_USB_DEVICE, AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_USB_ACCESSORY -> "USB microphone"
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO, AudioDeviceInfo.TYPE_BLE_HEADSET -> "Bluetooth microphone"
            else -> "External microphone"
        }
        return mapOf("id" to device.id.toString(),
            "name" to if (device.type == AudioDeviceInfo.TYPE_BUILTIN_MIC) "This phone (${Build.MODEL})" else device.productName.toString(),
            "kind" to kind)
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        stop()
        val token = generation.get()
        val preferredId = (arguments as? Map<*, *>)?.get("preferredId") as? String
        worker.execute {
            if (generation.get() != token) return@execute
            var local: AudioRecord? = null
            var previousMode: Int? = null
            var communicationRequested = false
            try {
                Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
                val choice = preferredId?.let { id ->
                    choices().firstOrNull { it.id == id }
                        ?: throw IllegalStateException("Selected microphone is disconnected. Choose another input.")
                }
                val deadline = SystemClock.elapsedRealtime() + 8000
                var preferred = choice?.device
                if (choice?.bluetooth == true) {
                    if (Build.VERSION.SDK_INT < 31) throw IllegalStateException("Bluetooth microphone selection requires Android 12 or newer.")
                    previousMode = audio.mode
                    audio.mode = AudioManager.MODE_IN_COMMUNICATION
                    communicationRequested = true
                    if (!audio.setCommunicationDevice(choice.device)) {
                        throw IllegalStateException("Bluetooth microphone connection was rejected. Reconnect the headset or select this phone.")
                    }
                    var source: AudioDeviceInfo? = null
                    while (generation.get() == token && SystemClock.elapsedRealtime() < deadline) {
                        source = audio.getDevices(AudioManager.GET_DEVICES_INPUTS)
                            .firstOrNull { sameBluetoothDevice(it, choice.device) }
                        if (audio.communicationDevice?.id == choice.device.id && source != null) break
                        Thread.sleep(50)
                    }
                    if (generation.get() != token) return@execute
                    if (audio.communicationDevice?.id != choice.device.id || source == null) {
                        throw IllegalStateException("Bluetooth microphone timed out. Reconnect the headset or select this phone.")
                    }
                    preferred = source
                }
                // Retain the legacy source, 44.1 kHz mono PCM16, buffer size
                // and normalization for every input.
                local = AudioRecord(MediaRecorder.AudioSource.DEFAULT, 44100,
                    AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, 12800)
                if (local.state != AudioRecord.STATE_INITIALIZED) {
                    throw IllegalStateException("The microphone cannot use the required capture format.")
                }
                recorder = local
                // Communication routing selects its own paired input. A second
                // per-recorder preference can compete with that route.
                if (choice?.bluetooth != true && preferred != null && !local.setPreferredDevice(preferred)) {
                    throw IllegalStateException("Android rejected this microphone. Choose another input.")
                }
                if (generation.get() != token) return@execute
                local.startRecording()
                val buffer = ShortArray(6400)
                var initialRoute: Int? = null
                while (generation.get() == token) {
                    val count = local.read(buffer, 0, buffer.size)
                    if (generation.get() != token) break
                    if (count <= 0) throw IllegalStateException("The microphone stopped providing readings.")
                    val route = local.routedDevice
                    val matches = route != null && if (choice?.bluetooth == true) {
                        sameBluetoothDevice(route, choice.device) &&
                            (Build.VERSION.SDK_INT >= 31 && audio.communicationDevice?.id == choice.device.id)
                    } else (preferred == null || route.id == preferred.id)
                    if (!matches) {
                        if (initialRoute == null && SystemClock.elapsedRealtime() < deadline) continue
                        throw IllegalStateException("The selected microphone did not become active. Reconnect the device or select this phone.")
                    }
                    if (route == null) continue
                    // Stop rather than carry quiet progress across a hardware change.
                    if (initialRoute != null && route.id != initialRoute) {
                        throw IllegalStateException("Microphone input changed. Retry the noise check.")
                    }
                    initialRoute = route.id
                    val identity = describe(route) + mapOf("id" to (choice?.id ?: route.id.toString()))
                    val packet = mapOf("samples" to List(count) { buffer[it].toDouble() / 32767.0 },
                        "device" to identity)
                    main.post { if (generation.get() == token) sink.success(packet) }
                }
            } catch (error: Exception) {
                main.post {
                    if (generation.get() == token) sink.error("MICROPHONE", error.message ?: "Microphone unavailable.", null)
                }
            } finally {
                try { if (local?.recordingState == AudioRecord.RECORDSTATE_RECORDING) local.stop() }
                catch (_: Exception) { }
                local?.release()
                if (recorder === local) recorder = null
                if (communicationRequested && Build.VERSION.SDK_INT >= 31) {
                    try { audio.clearCommunicationDevice() } catch (_: Exception) { }
                }
                previousMode?.let { mode -> try { audio.mode = mode } catch (_: Exception) { } }
            }
        }
    }

    override fun onCancel(arguments: Any?) { stop() }

    private fun stop() {
        generation.incrementAndGet()
        try { recorder?.stop() } catch (_: Exception) { }
    }

    fun dispose() {
        stop()
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
        worker.shutdown()
    }
}
