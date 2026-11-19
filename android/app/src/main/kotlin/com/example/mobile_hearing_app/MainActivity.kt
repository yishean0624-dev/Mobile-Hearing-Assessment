package com.example.mobile_hearing_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.AudioManager
import android.media.AudioDeviceInfo
import android.content.Context

class MainActivity : FlutterActivity() {
    private var ambientMicrophone: AmbientMicrophone? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ambientMicrophone = AmbientMicrophone(this, flutterEngine.dartExecutor.binaryMessenger)
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "auricheck/device_audio")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "outputs" -> result.success(audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).mapNotNull {
                            val kind = when (it.type) {
                                AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET -> "Wired"
                                AudioDeviceInfo.TYPE_USB_HEADSET -> "USB"
                                AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> "Bluetooth"
                                else -> if (android.os.Build.VERSION.SDK_INT >= 31 && it.type == AudioDeviceInfo.TYPE_BLE_HEADSET) "Bluetooth LE" else null
                            }
                            if (kind == null) null else mapOf("name" to (it.productName?.toString()?.takeIf { name -> name.isNotBlank() } ?: "$kind headphones"), "kind" to kind)
                        })
                        "connected" -> result.success(audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any {
                            it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                            it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                            it.type == AudioDeviceInfo.TYPE_USB_HEADSET ||
                            it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                            (android.os.Build.VERSION.SDK_INT >= 31 &&
                                it.type == AudioDeviceInfo.TYPE_BLE_HEADSET)
                        })
                        "volume" -> result.success(audio.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble() /
                            audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC))
                        "setVolume" -> {
                            val value = (call.arguments as Number).toDouble().coerceIn(0.0, 1.0)
                            audio.setStreamVolume(AudioManager.STREAM_MUSIC,
                                (value * audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)).toInt(), 0)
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
        ambientMicrophone?.dispose()
        ambientMicrophone = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
