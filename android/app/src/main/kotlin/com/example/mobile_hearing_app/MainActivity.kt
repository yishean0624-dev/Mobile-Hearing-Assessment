package com.example.mobile_hearing_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.AudioManager
import android.media.AudioDeviceInfo
import android.content.Context
import android.content.Intent
import android.app.Activity
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private var participantPlayback: ParticipantPlayback? = null
    private var guardVolume = false

    override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
        // Only consume keys delivered to our foreground participant session.
        if (guardVolume && hasWindowFocus() && (event.keyCode == android.view.KeyEvent.KEYCODE_VOLUME_UP ||
                    event.keyCode == android.view.KeyEvent.KEYCODE_VOLUME_DOWN)) return true
        return super.dispatchKeyEvent(event)
    }

    private var ambientMicrophone: AmbientMicrophone? = null
    private var exportResult: MethodChannel.Result? = null
    private var exportBytes: ByteArray? = null
    private var importResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "auricheck/calibration_export")
            .setMethodCallHandler { call, result ->
                if (call.method == "open") {
                    if (importResult != null) { result.error("BUSY", "Import already open", null) }
                    else {
                        importResult = result
                        try {
                            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                            }, 7402)
                        } catch (e: Exception) {
                            importResult = null
                            result.error("IMPORT", e.message, null)
                        }
                    }
                }
                else if (call.method != "save") { result.notImplemented() }
                else if (exportResult != null) { result.error("BUSY", "Export already open", null) }
                else {
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes == null) { result.error("DATA", "Missing workbook", null) }
                    else {
                        exportResult = result
                        exportBytes = bytes
                        try {
                            startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                                putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "calibration.xlsx")
                            }, 7401)
                        } catch (e: Exception) {
                            exportResult = null; exportBytes = null
                            result.error("EXPORT", e.message, null)
                        }
                    }
                }
            }
        ambientMicrophone = AmbientMicrophone(this, flutterEngine.dartExecutor.binaryMessenger)
        participantPlayback = ParticipantPlayback(this, flutterEngine.dartExecutor.binaryMessenger)
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "auricheck/device_audio")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "guardVolume" -> {
                            guardVolume = call.arguments == true
                            result.success(null)
                        }
                        "phoneModel" -> result.success("${android.os.Build.MANUFACTURER} ${android.os.Build.MODEL}")
                        "outputs" -> result.success(audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).mapNotNull {
                            val kind = when (it.type) {
                                AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET -> "Wired"
                                AudioDeviceInfo.TYPE_USB_HEADSET -> "USB"
                                AudioDeviceInfo.TYPE_USB_DEVICE -> if (call.arguments == "participant") "USB audio" else null
                                AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> "Bluetooth"
                                else -> if (android.os.Build.VERSION.SDK_INT >= 31 && it.type == AudioDeviceInfo.TYPE_BLE_HEADSET) "Bluetooth LE" else null
                            }
                            if (kind == null) null else mapOf("name" to (it.productName?.toString()?.takeIf { name -> name.isNotBlank() } ?: "$kind headphones"), "kind" to kind, "address" to (if (android.os.Build.VERSION.SDK_INT >= 28) it.address else ""), "id" to it.id, "canRoute" to (android.os.Build.VERSION.SDK_INT >= 28))
                        })
                        "connected" -> result.success(audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any {
                            it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                            it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                            it.type == AudioDeviceInfo.TYPE_USB_HEADSET ||
                            (call.arguments == "participant" && it.type == AudioDeviceInfo.TYPE_USB_DEVICE) ||
                            it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                            (android.os.Build.VERSION.SDK_INT >= 31 &&
                                it.type == AudioDeviceInfo.TYPE_BLE_HEADSET)
                        })
                        "volumeSteps" -> result.success(audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC))
                        "volume" -> result.success(audio.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble() /
                            audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC))
                        "setVolume" -> {
                            val value = (call.arguments as Number).toDouble().coerceIn(0.0, 1.0)
                            audio.setStreamVolume(AudioManager.STREAM_MUSIC,
                                (value * audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)).roundToInt(), 0)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("DEVICE_AUDIO", error.message, null)
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        importResult?.error("CLOSED", "Import interrupted", null)
        importResult = null
        exportResult?.error("CLOSED", "Export interrupted", null)
        exportResult = null; exportBytes = null
        guardVolume = false
        participantPlayback?.dispose()
        participantPlayback = null
        ambientMicrophone?.dispose()
        ambientMicrophone = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 7402) {
            val pending = importResult ?: return
            importResult = null
            if (resultCode != Activity.RESULT_OK) { pending.success(null); return }
            try {
                val uri = data?.data ?: throw IllegalStateException("Missing file")
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val output = java.io.ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    var total = 0
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        total += count
                        if (total > 10 * 1024 * 1024) throw IllegalArgumentException("Workbook too large")
                        output.write(buffer, 0, count)
                    }
                    output.toByteArray()
                } ?: throw IllegalStateException("Cannot open file")
                pending.success(bytes)
            } catch (e: Exception) { pending.error("IMPORT", e.message, null) }
            return
        }
        if (requestCode != 7401) return
        val pending = exportResult ?: return
        val bytes = exportBytes
        exportResult = null; exportBytes = null
        if (resultCode != Activity.RESULT_OK) { pending.success(false); return }
        try {
            val uri = data?.data ?: throw IllegalStateException("Missing destination")
            val output = contentResolver.openOutputStream(uri) ?: throw IllegalStateException("Cannot open destination")
            output.use { it.write(bytes ?: throw IllegalStateException("Missing workbook")) }
            pending.success(true)
        } catch (e: Exception) { pending.error("EXPORT", e.message, null) }
    }
}
