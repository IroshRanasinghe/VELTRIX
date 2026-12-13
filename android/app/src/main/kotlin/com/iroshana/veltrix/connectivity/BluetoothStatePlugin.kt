package com.iroshana.veltrix.connectivity

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel

/**
 * The Bluetooth adapter's on/off state for the Flutter Status screen.
 *
 * Event channel `com.iroshana.veltrix/bluetooth` (must match
 * `connectivity_platform_channel.dart`): `true` (on), `false` (off) or
 * `null` (no adapter, or the state can't be read). Reads
 * `BluetoothAdapter.isEnabled` and listens for `ACTION_STATE_CHANGED`;
 * both need the legacy `BLUETOOTH` permission up to Android 11 and no
 * permission from Android 12. No device names are read.
 */
class BluetoothStatePlugin : FlutterPlugin, EventChannel.StreamHandler {
    private var channel: EventChannel? = null
    private var context: Context? = null
    private var receiver: BroadcastReceiver? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = EventChannel(binding.binaryMessenger, CHANNEL).apply {
            setStreamHandler(this@BluetoothStatePlugin)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        stop()
        channel?.setStreamHandler(null)
        channel = null
        context = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val context = context ?: return events.endOfStream()
        val adapter = (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
        if (adapter == null) {
            events.success(null)
            return
        }
        events.success(
            try {
                adapter.isEnabled
            } catch (e: SecurityException) {
                null
            },
        )
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                when (intent.getIntExtra(BluetoothAdapter.EXTRA_STATE, BluetoothAdapter.ERROR)) {
                    BluetoothAdapter.STATE_ON -> events.success(true)
                    BluetoothAdapter.STATE_OFF -> events.success(false)
                    // Turning on/off: wait for the final state.
                }
            }
        }
        val filter = IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED)
        // A system broadcast: delivered to a not-exported receiver too.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filter)
        }
        this.receiver = receiver
    }

    override fun onCancel(arguments: Any?) = stop()

    private fun stop() {
        val receiver = receiver ?: return
        this.receiver = null
        try {
            context?.unregisterReceiver(receiver)
        } catch (e: IllegalArgumentException) {
            // Already unregistered.
        }
    }

    companion object {
        const val CHANNEL = "com.iroshana.veltrix/bluetooth"
    }
}
