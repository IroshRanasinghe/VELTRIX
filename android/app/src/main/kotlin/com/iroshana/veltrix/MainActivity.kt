package com.iroshana.veltrix

import com.iroshana.veltrix.connectivity.BluetoothStatePlugin
import com.iroshana.veltrix.connectivity.ConnectivitySettingsPlugin
import com.iroshana.veltrix.connectivity.GnssStatusPlugin
import com.iroshana.veltrix.media.MediaCenterPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(MediaCenterPlugin())
        flutterEngine.plugins.add(GnssStatusPlugin())
        flutterEngine.plugins.add(BluetoothStatePlugin())
        flutterEngine.plugins.add(ConnectivitySettingsPlugin())
    }
}
