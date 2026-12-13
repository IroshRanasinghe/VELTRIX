package com.iroshana.veltrix.connectivity

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.GnssStatus
import android.location.LocationManager
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel

/**
 * Per-satellite GNSS signal for the Flutter Status and GPS screens.
 *
 * Event channel `com.iroshana.veltrix/gnss` (must match
 * `connectivity_platform_channel.dart`). Each event is a list of
 * `{svid: Int, constellation: String, cn0: Double, used: Boolean}`.
 * The receiver reports satellites only while some app requests location
 * (VELTRIX does, through geolocator). Without the location permission the
 * stream sends an error and ends; Dart listens again once it is granted.
 */
class GnssStatusPlugin : FlutterPlugin, EventChannel.StreamHandler {
    private var channel: EventChannel? = null
    private var context: Context? = null
    private var callback: GnssStatus.Callback? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = EventChannel(binding.binaryMessenger, CHANNEL).apply {
            setStreamHandler(this@GnssStatusPlugin)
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
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            events.endOfStream()
            return
        }
        if (context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            events.error("permission", "Location permission is missing", null)
            events.endOfStream()
            return
        }
        val callback = object : GnssStatus.Callback() {
            override fun onSatelliteStatusChanged(status: GnssStatus) {
                events.success(encode(status))
            }

            // The engine stopped (nobody requests location): nothing heard.
            override fun onStopped() {
                events.success(emptyList<Map<String, Any>>())
            }
        }
        try {
            manager.registerGnssStatusCallback(callback, mainHandler)
            this.callback = callback
        } catch (e: SecurityException) {
            events.error("permission", e.message, null)
            events.endOfStream()
        }
    }

    override fun onCancel(arguments: Any?) = stop()

    private fun stop() {
        val callback = callback ?: return
        this.callback = null
        val manager = context?.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        manager?.unregisterGnssStatusCallback(callback)
    }

    private fun encode(status: GnssStatus): List<Map<String, Any>> =
        (0 until status.satelliteCount).map { i ->
            mapOf(
                "svid" to status.getSvid(i),
                "constellation" to constellation(status.getConstellationType(i)),
                "cn0" to status.getCn0DbHz(i).toDouble(),
                "used" to status.usedInFix(i),
            )
        }

    private fun constellation(type: Int): String = when (type) {
        GnssStatus.CONSTELLATION_GPS -> "gps"
        GnssStatus.CONSTELLATION_GLONASS -> "glonass"
        GnssStatus.CONSTELLATION_GALILEO -> "galileo"
        GnssStatus.CONSTELLATION_BEIDOU -> "beidou"
        GnssStatus.CONSTELLATION_QZSS -> "qzss"
        GnssStatus.CONSTELLATION_SBAS -> "sbas"
        GnssStatus.CONSTELLATION_IRNSS -> "irnss"
        else -> "unknown"
    }

    companion object {
        const val CHANNEL = "com.iroshana.veltrix/gnss"
    }
}
