package com.iroshana.veltrix.media

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.EventChannel

/**
 * Streams the media volume and the Bluetooth audio outputs that are connected.
 *
 * Event payload: `{volume, minVolume, maxVolume, muted, fixed, bluetooth: [names]}`.
 * Every change, whether it comes from VELTRIX, hardware keys or steering-wheel
 * buttons, arrives here, so the slider always shows the real level.
 */
class AudioMonitor(private val context: Context) : EventChannel.StreamHandler {
    private val main = Handler(Looper.getMainLooper())
    private val audio = context.getSystemService(AudioManager::class.java)
    private var sink: EventChannel.EventSink? = null
    private var registered = false

    private val volumeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val stream = intent.getIntExtra(EXTRA_VOLUME_STREAM_TYPE, AudioManager.STREAM_MUSIC)
            if (stream == AudioManager.STREAM_MUSIC) emit()
        }
    }

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) = emit()
        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) = emit()
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        if (!registered) {
            val filter = IntentFilter().apply {
                addAction(VOLUME_CHANGED_ACTION)
                addAction(STREAM_MUTE_CHANGED_ACTION)
            }
            // Sent by the system; exported so OEM builds that send it from
            // another uid still reach us. It only triggers a re-read.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(volumeReceiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                context.registerReceiver(volumeReceiver, filter)
            }
            audio.registerAudioDeviceCallback(deviceCallback, main)
            registered = true
        }
        emit()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
        unregister()
    }

    fun refresh() = emit()

    fun dispose() {
        sink = null
        unregister()
    }

    /** Returns false when the volume is fixed (e.g. controlled by the car amp) or DND blocks it. */
    fun setVolume(level: Int): Boolean {
        if (audio.isVolumeFixed) return false
        val clamped = level.coerceIn(minVolume(), audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC))
        return try {
            audio.setStreamVolume(AudioManager.STREAM_MUSIC, clamped, 0)
            emit()
            true
        } catch (e: SecurityException) {
            Log.w(TAG, "Volume change refused", e)
            false
        }
    }

    fun setMuted(muted: Boolean): Boolean {
        if (audio.isVolumeFixed) return false
        return try {
            val direction = if (muted) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE
            audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, direction, 0)
            emit()
            true
        } catch (e: SecurityException) {
            Log.w(TAG, "Mute change refused", e)
            false
        }
    }

    private fun unregister() {
        if (!registered) return
        try {
            context.unregisterReceiver(volumeReceiver)
        } catch (e: IllegalArgumentException) {
            // Already unregistered.
        }
        audio.unregisterAudioDeviceCallback(deviceCallback)
        registered = false
    }

    private fun minVolume(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) audio.getStreamMinVolume(AudioManager.STREAM_MUSIC) else 0

    private fun emit() {
        val events = sink ?: return
        val bluetooth = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            .filter { it.type in BLUETOOTH_MEDIA_TYPES }
            .map { it.productName?.toString()?.takeIf(String::isNotBlank) ?: "Bluetooth device" }
            .distinct()
        events.success(
            mapOf(
                "volume" to audio.getStreamVolume(AudioManager.STREAM_MUSIC),
                "minVolume" to minVolume(),
                "maxVolume" to audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC),
                "muted" to audio.isStreamMute(AudioManager.STREAM_MUSIC),
                "fixed" to audio.isVolumeFixed,
                "bluetooth" to bluetooth,
            ),
        )
    }

    private companion object {
        const val TAG = "VeltrixAudio"

        // Not in the public SDK, but sent by every Android version since 4.0.
        const val VOLUME_CHANGED_ACTION = "android.media.VOLUME_CHANGED_ACTION"
        const val STREAM_MUTE_CHANGED_ACTION = "android.media.STREAM_MUTE_CHANGED_ACTION"
        const val EXTRA_VOLUME_STREAM_TYPE = "android.media.EXTRA_VOLUME_STREAM_TYPE"

        /** A2DP, plus LE Audio headset/speaker/broadcast (API 31+). */
        val BLUETOOTH_MEDIA_TYPES = setOf(
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            26, // TYPE_BLE_HEADSET
            27, // TYPE_BLE_SPEAKER
            30, // TYPE_BLE_BROADCAST
        )
    }
}
