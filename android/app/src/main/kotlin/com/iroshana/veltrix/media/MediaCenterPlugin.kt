package com.iroshana.veltrix.media

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Platform side of the Flutter `media` feature.
 *
 * Channels (names must match `media_platform_channel.dart`):
 * - `com.iroshana.veltrix/media`: commands and queries
 * - `com.iroshana.veltrix/media/sessions`: active media sessions
 * - `com.iroshana.veltrix/media/audio`: volume and Bluetooth outputs
 */
class MediaCenterPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var methods: MethodChannel? = null
    private var sessionEvents: EventChannel? = null
    private var audioEvents: EventChannel? = null
    private var apps: MediaApps? = null
    private var sessions: MediaSessionMonitor? = null
    private var audio: AudioMonitor? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        val apps = MediaApps(context).also { apps = it }
        val sessions = MediaSessionMonitor(context, apps).also { sessions = it }
        val audio = AudioMonitor(context).also { audio = it }
        methods = MethodChannel(binding.binaryMessenger, "$CHANNEL").apply { setMethodCallHandler(this@MediaCenterPlugin) }
        sessionEvents = EventChannel(binding.binaryMessenger, "$CHANNEL/sessions").apply { setStreamHandler(sessions) }
        audioEvents = EventChannel(binding.binaryMessenger, "$CHANNEL/audio").apply { setStreamHandler(audio) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methods?.setMethodCallHandler(null)
        sessionEvents?.setStreamHandler(null)
        audioEvents?.setStreamHandler(null)
        sessions?.dispose()
        audio?.dispose()
        methods = null
        sessionEvents = null
        audioEvents = null
        sessions = null
        audio = null
        apps = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val sessions = sessions ?: return result.error("detached", "Media plugin is detached", null)
        val audio = audio!!
        val apps = apps!!
        try {
            when (call.method) {
                "refresh" -> {
                    sessions.refresh()
                    audio.refresh()
                    result.success(null)
                }
                "openNotificationAccessSettings" -> result.success(sessions.openAccessSettings())
                "command" -> result.success(
                    sessions.command(
                        call.argument<String>("sessionId")!!,
                        call.argument<String>("action")!!,
                        call.argument<Number>("positionMs")?.toLong(),
                        call.argument<String>("customAction"),
                        call.argument<Boolean>("liked"),
                    ),
                )
                "artwork" -> result.success(sessions.artwork(call.argument<String>("artworkId")!!))
                "playRecent" -> result.success(
                    sessions.playRecent(
                        call.argument<String>("package")!!,
                        call.argument<String>("mediaId"),
                        call.argument<String>("title")!!,
                        call.argument<String>("artist"),
                    ),
                )
                "setVolume" -> result.success(audio.setVolume(call.argument<Int>("volume")!!))
                "setMuted" -> result.success(audio.setMuted(call.argument<Boolean>("muted")!!))
                "mediaApps" -> result.success(apps.list(call.argument<List<String>>("candidates").orEmpty()))
                "launchApp" -> result.success(apps.launch(call.argument<String>("package")!!))
                "openStore" -> result.success(apps.openStore(call.argument<String>("package")!!))
                "openBluetoothSettings" -> result.success(apps.openBluetoothSettings())
                else -> result.notImplemented()
            }
        } catch (e: SecurityException) {
            result.error("permission", e.message, null)
        } catch (e: Exception) {
            result.error("failed", e.message ?: e.javaClass.simpleName, null)
        }
    }

    private companion object {
        const val CHANNEL = "com.iroshana.veltrix/media"
    }
}
