package com.iroshana.veltrix.media

import android.service.notification.NotificationListenerService

/**
 * Android only lets apps that hold notification access read other apps'
 * media sessions (MediaSessionManager.getActiveSessions). This service is
 * that access grant: VELTRIX does not read notification contents.
 *
 * When the user grants access the system binds this service, which tells the
 * session monitor to start listening without waiting for an app resume.
 */
class MediaNotificationListener : NotificationListenerService() {
    override fun onListenerConnected() {
        super.onListenerConnected()
        onConnectionChanged?.invoke()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        onConnectionChanged?.invoke()
    }

    companion object {
        /** Set by [MediaSessionMonitor] while Flutter listens; runs on the main thread. */
        @Volatile
        var onConnectionChanged: (() -> Unit)? = null
    }
}
