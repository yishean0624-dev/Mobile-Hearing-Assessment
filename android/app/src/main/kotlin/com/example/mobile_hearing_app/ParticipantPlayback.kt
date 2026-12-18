package com.example.mobile_hearing_app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.AudioRouting
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Participant playback only. Each tone and its concurrent masker request the same output. */
class ParticipantPlayback(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "auricheck/participant_playback")
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val main = Handler(Looper.getMainLooper())
    private val playing = mutableMapOf<String, Track>()

    private inner class Track(val key: String, val session: Int, val request: Int,
                              val mask: Boolean, val deviceId: Int, var pending: MethodChannel.Result?) {
        val player = MediaPlayer()
        val current get() = playing[key] === this

        fun close() {
            if (!current) return
            playing.remove(key)
            player.release()
            pending?.success(false)
            pending = null
        }

        private var probing = true
        private var seeking = false
        private var retries = 0
        var left = 0f
        var right = 0f

        fun fail(reason: String = "route lost") {
            if (!current) return
            android.util.Log.w("AuricheckRoute", reason)
            val reply = pending
            pending = null
            stop(session)
            if (reply != null) reply.error("OUTPUT", "Playback interrupted", null)
            else channel.invokeMethod("interrupted", request)
        }

        fun verify() {
            if (!current || seeking || Build.VERSION.SDK_INT < 28) return
            try {
                val routes = if (Build.VERSION.SDK_INT >= 36) {
                    player.routedDevices
                } else {
                    listOfNotNull(player.routedDevice)
                }
                // Android can publish the initial route asynchronously. Never
                // expose a stimulus during route negotiation. On an established
                // route, fail immediately if the output changes.
                if (routes.singleOrNull()?.id != deviceId) {
                    if (probing && retries++ < 40) {
                        main.postDelayed({ if (current && probing) verify() }, 25)
                    } else {
                        fail("Requested output unavailable (${routes.size} routed)")
                    }
                    return
                }
                if (!probing) return
                probing = false
                seeking = true
                player.pause()
                player.setOnSeekCompleteListener {
                    if (!current || !seeking) return@setOnSeekCompleteListener
                    try {
                        player.setVolume(left, right)
                        player.start()
                        seeking = false
                        pending?.success(true)
                        pending = null
                        main.postDelayed({ if (current) verify() }, 100)
                    } catch (e: Exception) {
                        fail("Cannot start: ${e.javaClass.simpleName}")
                    }
                }
                player.seekTo(0L, MediaPlayer.SEEK_CLOSEST)
            } catch (e: Exception) {
                fail("Cannot verify: ${e.javaClass.simpleName}")
            }
        }
    }

    init {
        channel.setMethodCallHandler { call, result ->
            val session = call.argument<Int>("session")!!
            when (call.method) {
                "stop" -> {
                    stop(session)
                    result.success(null)
                }
                "play" -> start(call, result, session)
                else -> result.notImplemented()
            }
        }
    }

    private fun start(call: MethodCall, result: MethodChannel.Result, session: Int) {
        val id = call.argument<Int>("output")!!
        val device = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).firstOrNull { it.id == id }
        if (Build.VERSION.SDK_INT < 28 || device == null) {
            result.error("OUTPUT", "Output unavailable", null)
            return
        }
        val mask = call.argument<Boolean>("mask")!!
        val key = "$session/$mask"
        playing[key]?.close()
        val track = Track(key, session, call.argument<Int>("request")!!, mask, id, result)
        playing[key] = track
        try {
            val asset = FlutterInjector.instance().flutterLoader()
                .getLookupKeyForAsset(call.argument<String>("asset")!!)
            val gain = call.argument<Double>("volume")!!.toFloat()
            val balance = call.argument<Double>("balance")!!.toFloat()
            track.player.apply {
                setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
                context.assets.openFd(asset).use { setDataSource(it.fileDescriptor, it.startOffset, it.length) }
                isLooping = mask
                // Match audioplayers' linear balance for both tones and noise.
                track.left = minOf(1f, 1f - balance) * gain
                track.right = minOf(1f, 1f + balance) * gain
                setVolume(0f, 0f)
                setOnErrorListener { _, what, extra -> track.fail("Media error $what/$extra"); true }
                setOnCompletionListener {
                    if (track.current && !mask) {
                        stop(session)
                        channel.invokeMethod("completed", track.request)
                    }
                }
                setOnPreparedListener { player ->
                    if (!track.current) return@setOnPreparedListener
                    try {
                        check(player.setPreferredDevice(device))
                        player.addOnRoutingChangedListener(AudioRouting.OnRoutingChangedListener {
                            track.verify()
                        }, main)
                        player.start()
                        track.verify()
                    } catch (e: Exception) {
                        track.fail("Output selection failed: ${e.javaClass.simpleName}")
                    }
                }
                prepareAsync()
                main.postDelayed({ if (track.pending != null) track.fail("Route check timed out") }, 5000)
            }
        } catch (e: Exception) {
            track.fail("Preparation failed: ${e.javaClass.simpleName}")
        }
    }

    private fun stop(session: Int) {
        playing.values.filter { it.session == session }.forEach { it.close() }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        playing.values.toList().forEach { it.close() }
    }
}
