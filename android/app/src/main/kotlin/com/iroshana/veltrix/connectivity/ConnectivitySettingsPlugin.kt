package com.iroshana.veltrix.connectivity

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Opens the system Bluetooth and Wi-Fi settings from the Flutter Status
 * screen.
 *
 * Method channel `com.iroshana.veltrix/connectivity` (must match
 * `connectivity_platform_channel.dart`): `openSettings({panel})` with
 * `bluetooth` or `wifi`, returning whether a settings screen opened. Some
 * head units lack these screens; it then falls back to the wireless
 * settings, else returns `false`.
 */
class ConnectivitySettingsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler(this@ConnectivitySettingsPlugin)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val context = context ?: return result.error("detached", "Connectivity plugin is detached", null)
        when (call.method) {
            "openSettings" -> {
                val action = when (call.argument<String>("panel")) {
                    "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
                    "wifi" -> Settings.ACTION_WIFI_SETTINGS
                    else -> return result.error("bad-panel", "Unknown settings panel", null)
                }
                result.success(open(context, action) || open(context, Settings.ACTION_WIRELESS_SETTINGS))
            }
            else -> result.notImplemented()
        }
    }

    private fun open(context: Context, action: String): Boolean = try {
        context.startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    companion object {
        const val CHANNEL = "com.iroshana.veltrix/connectivity"
    }
}
