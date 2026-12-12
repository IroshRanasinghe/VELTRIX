package com.iroshana.veltrix.media

import android.app.NotificationManager
import android.app.SearchManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadata
import android.media.Rating
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.MediaStore
import android.provider.Settings
import android.util.Log
import android.util.LruCache
import io.flutter.plugin.common.EventChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/**
 * Watches every active media session on the device (Spotify, YouTube Music,
 * radio apps, Bluetooth audio, ...) and streams their real metadata and
 * playback state to Flutter. Commands go to the owning app through its
 * MediaController, so VELTRIX never plays or fakes audio itself.
 *
 * Event payload: `{access: "granted" | "denied", sessions: [ {...} ]}`, in the
 * system's priority order (most recently active first).
 *
 * All state lives on the main thread; only artwork encoding runs on [io].
 */
class MediaSessionMonitor(
    private val context: Context,
    private val apps: MediaApps,
) : EventChannel.StreamHandler {

    private val main = Handler(Looper.getMainLooper())
    private val manager = context.getSystemService(MediaSessionManager::class.java)
    private val component = ComponentName(context, MediaNotificationListener::class.java)
    private val io = Executors.newSingleThreadExecutor()
    private val artworkCache = object : LruCache<String, ByteArray>(ARTWORK_CACHE_BYTES) {
        override fun sizeOf(key: String, value: ByteArray) = value.size
    }

    private var sink: EventChannel.EventSink? = null
    private var listening = false
    private val tracked = LinkedHashMap<String, TrackedSession>()
    private var order: List<String> = emptyList()
    private var emitScheduled = false

    private val sessionsChanged = MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
        update(controllers.orEmpty())
    }

    private inner class TrackedSession(val id: String, val controller: MediaController) :
        MediaController.Callback() {
        var metadata: MediaMetadata? = controller.metadata
        var state: PlaybackState? = controller.playbackState
        var artworkId: String? = null
        var artworkUrl: String? = null
        var artworkGeneration = 0
        var lastBitmap: Bitmap? = null
        var lastArtworkUri: String? = null

        override fun onPlaybackStateChanged(state: PlaybackState?) {
            this.state = state
            scheduleEmit()
        }

        override fun onMetadataChanged(metadata: MediaMetadata?) {
            this.metadata = metadata
            resolveArtwork(this)
            scheduleEmit()
        }

        override fun onSessionDestroyed() {
            forget(id)
            scheduleEmit()
        }
    }

    // region EventChannel.StreamHandler

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        MediaNotificationListener.onConnectionChanged = { main.post { refresh() } }
        start()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
        MediaNotificationListener.onConnectionChanged = null
        stopListening()
    }

    // endregion

    /** Re-checks access (it may have been granted or revoked in Settings). */
    fun refresh() {
        if (sink != null) start()
    }

    fun dispose() {
        sink = null
        MediaNotificationListener.onConnectionChanged = null
        stopListening()
        io.shutdownNow()
    }

    fun hasAccess(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            val notifications = context.getSystemService(NotificationManager::class.java)
            return notifications.isNotificationListenerAccessGranted(component)
        }
        val enabled = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
            ?: return false
        return enabled.split(':').any { ComponentName.unflattenFromString(it) == component }
    }

    /** Opens the system screen where the user grants notification access. */
    fun openAccessSettings(): Boolean {
        val detail = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, component.flattenToString())
        } else {
            null
        }
        return listOfNotNull(detail, Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
            .any { apps.startActivity(it) }
    }

    fun artwork(id: String): ByteArray? = artworkCache.get(id)

    /**
     * Sends a transport command to the app that owns session [id].
     *
     * `custom` forwards one of the app's own custom actions (shuffle, like,
     * ...) by its action id; `rate` sets the user rating (heart or thumb) when
     * the app supports rating.
     */
    fun command(
        id: String,
        action: String,
        positionMs: Long?,
        customAction: String? = null,
        liked: Boolean? = null,
    ): Boolean {
        val session = tracked[id] ?: return false
        val controls = session.controller.transportControls
        when (action) {
            "play" -> controls.play()
            "pause" -> controls.pause()
            "next" -> controls.skipToNext()
            "previous" -> controls.skipToPrevious()
            "stop" -> controls.stop()
            "seek" -> controls.seekTo(positionMs ?: return false)
            "custom" -> {
                val custom = customAction ?: return false
                if (session.state?.customActions.orEmpty().none { it.action == custom }) return false
                controls.sendCustomAction(custom, Bundle())
            }
            "rate" -> controls.setRating(rating(session.controller.ratingType, liked ?: return false) ?: return false)
            else -> return false
        }
        return true
    }

    private fun rating(type: Int, liked: Boolean): Rating? = when (type) {
        Rating.RATING_HEART -> Rating.newHeartRating(liked)
        Rating.RATING_THUMB_UP_DOWN ->
            if (liked) Rating.newThumbRating(true) else Rating.newUnratedRating(Rating.RATING_THUMB_UP_DOWN)
        else -> null
    }

    /**
     * Asks [packageName] to play a track the user heard before. Tries, in
     * order: the app's live session (by media id, then by search), the
     * standard "play from search" intent, and finally just opening the app.
     *
     * Returns `requested`, `opened` or `unavailable`. A request is not a
     * guarantee: the app decides, and the real outcome arrives as session
     * state.
     */
    fun playRecent(packageName: String, mediaId: String?, title: String, artist: String?): String {
        val session = order.mapNotNull { tracked[it] }.firstOrNull { it.controller.packageName == packageName }
        val actions = session?.state?.actions ?: 0L
        val query = listOfNotNull(title, artist).joinToString(" ")
        if (session != null) {
            val controls = session.controller.transportControls
            if (mediaId != null && actions and PlaybackState.ACTION_PLAY_FROM_MEDIA_ID != 0L) {
                controls.playFromMediaId(mediaId, null)
                return "requested"
            }
            if (actions and PlaybackState.ACTION_PLAY_FROM_SEARCH != 0L) {
                controls.playFromSearch(query, Bundle())
                return "requested"
            }
        }
        val search = Intent(MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH)
            .setPackage(packageName)
            .putExtra(SearchManager.QUERY, query)
            .putExtra(MediaStore.EXTRA_MEDIA_FOCUS, MediaStore.Audio.Media.ENTRY_CONTENT_TYPE)
            .putExtra(MediaStore.EXTRA_MEDIA_TITLE, title)
        if (artist != null) search.putExtra(MediaStore.EXTRA_MEDIA_ARTIST, artist)
        if (apps.startActivity(search)) return "requested"
        return if (apps.launch(packageName)) "opened" else "unavailable"
    }

    // region Session tracking

    private fun start() {
        if (!hasAccess()) {
            stopListening()
            emitDenied()
            return
        }
        try {
            if (!listening) {
                manager.addOnActiveSessionsChangedListener(sessionsChanged, component, main)
                listening = true
            }
            update(manager.getActiveSessions(component))
        } catch (e: SecurityException) {
            // Access was revoked between the check and the call.
            Log.w(TAG, "Media session access denied", e)
            stopListening()
            emitDenied()
        }
    }

    private fun stopListening() {
        if (listening) {
            manager.removeOnActiveSessionsChangedListener(sessionsChanged)
            listening = false
        }
        tracked.keys.toList().forEach(::forget)
        order = emptyList()
    }

    private fun update(controllers: List<MediaController>) {
        val ids = ArrayList<String>(controllers.size)
        for (controller in controllers) {
            val id = "${controller.packageName}#${Integer.toHexString(controller.sessionToken.hashCode())}"
            if (id in ids) continue
            ids += id
            if (!tracked.containsKey(id)) {
                val session = TrackedSession(id, controller)
                tracked[id] = session
                controller.registerCallback(session, main)
                resolveArtwork(session)
            }
        }
        (tracked.keys - ids.toSet()).forEach(::forget)
        order = ids
        scheduleEmit()
    }

    private fun forget(id: String) {
        tracked.remove(id)?.let { it.controller.unregisterCallback(it) }
        order = order - id
    }

    // endregion

    // region Emitting

    /** Coalesces bursts (metadata + state usually change together). */
    private fun scheduleEmit() {
        if (emitScheduled) return
        emitScheduled = true
        main.postDelayed({
            emitScheduled = false
            emit()
        }, EMIT_COALESCE_MS)
    }

    private fun emit() {
        val events = sink ?: return
        val sessions = order.mapNotNull { tracked[it] }.map(::describe)
        events.success(mapOf("access" to "granted", "sessions" to sessions))
    }

    private fun emitDenied() {
        sink?.success(mapOf("access" to "denied", "sessions" to emptyList<Any>()))
    }

    private fun describe(session: TrackedSession): Map<String, Any?> {
        val metadata = session.metadata
        val state = session.state
        val packageName = session.controller.packageName
        val duration = metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION)?.takeIf { it > 0 }

        // PlaybackState holds the position at lastPositionUpdateTime; bring it
        // up to now so Flutter only has to extrapolate from this message.
        var position: Long? = state?.position?.takeIf { it >= 0 }
        if (position != null && state?.state == PlaybackState.STATE_PLAYING && state.lastPositionUpdateTime > 0) {
            val elapsed = SystemClock.elapsedRealtime() - state.lastPositionUpdateTime
            position += (elapsed * state.playbackSpeed).toLong()
        }
        if (position != null) {
            position = if (duration != null) position.coerceIn(0, duration) else position.coerceAtLeast(0)
        }

        return mapOf(
            "id" to session.id,
            "package" to packageName,
            "appName" to apps.label(packageName),
            "status" to statusName(state?.state),
            "positionMs" to position,
            "speed" to (state?.playbackSpeed ?: 0f).toDouble(),
            "durationMs" to duration,
            "title" to metadata.text(MediaMetadata.METADATA_KEY_TITLE, MediaMetadata.METADATA_KEY_DISPLAY_TITLE),
            "artist" to metadata.text(
                MediaMetadata.METADATA_KEY_ARTIST,
                MediaMetadata.METADATA_KEY_ALBUM_ARTIST,
                MediaMetadata.METADATA_KEY_AUTHOR,
                MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE,
            ),
            "album" to metadata.text(MediaMetadata.METADATA_KEY_ALBUM),
            "mediaId" to metadata.text(MediaMetadata.METADATA_KEY_MEDIA_ID),
            "artworkId" to session.artworkId,
            "artworkUrl" to session.artworkUrl,
            "actions" to actionNames(state?.actions ?: 0L),
            "customActions" to state?.customActions.orEmpty().map {
                mapOf("action" to it.action, "name" to it.name?.toString().orEmpty())
            },
            "ratingType" to ratingTypeName(session.controller.ratingType),
            "liked" to liked(metadata),
            "error" to state?.takeIf { it.state == PlaybackState.STATE_ERROR }?.errorMessage?.toString(),
        )
    }

    private fun MediaMetadata?.text(vararg keys: String): String? {
        if (this == null) return null
        return keys.firstNotNullOfOrNull { key -> getText(key)?.toString()?.trim()?.takeIf(String::isNotEmpty) }
    }

    private fun statusName(state: Int?): String = when (state) {
        PlaybackState.STATE_PLAYING, PlaybackState.STATE_FAST_FORWARDING, PlaybackState.STATE_REWINDING -> "playing"
        PlaybackState.STATE_PAUSED -> "paused"
        PlaybackState.STATE_STOPPED -> "stopped"
        PlaybackState.STATE_BUFFERING -> "buffering"
        PlaybackState.STATE_CONNECTING -> "connecting"
        PlaybackState.STATE_SKIPPING_TO_NEXT,
        PlaybackState.STATE_SKIPPING_TO_PREVIOUS,
        PlaybackState.STATE_SKIPPING_TO_QUEUE_ITEM -> "skipping"
        PlaybackState.STATE_ERROR -> "error"
        else -> "none"
    }

    private fun ratingTypeName(type: Int): String = when (type) {
        Rating.RATING_HEART -> "heart"
        Rating.RATING_THUMB_UP_DOWN -> "thumb"
        else -> "none"
    }

    /** The user's own rating of the current track, when the app publishes it. */
    private fun liked(metadata: MediaMetadata?): Boolean? {
        val rating = metadata?.getRating(MediaMetadata.METADATA_KEY_USER_RATING) ?: return null
        if (!rating.isRated) return false
        return when (rating.ratingStyle) {
            Rating.RATING_HEART -> rating.hasHeart()
            Rating.RATING_THUMB_UP_DOWN -> rating.isThumbUp
            else -> null
        }
    }

    private fun actionNames(actions: Long): List<String> {
        fun has(mask: Long) = actions and mask != 0L
        return buildList {
            if (has(PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PLAY_PAUSE)) add("play")
            if (has(PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE)) add("pause")
            if (has(PlaybackState.ACTION_SKIP_TO_NEXT)) add("next")
            if (has(PlaybackState.ACTION_SKIP_TO_PREVIOUS)) add("previous")
            if (has(PlaybackState.ACTION_SEEK_TO)) add("seek")
            if (has(PlaybackState.ACTION_STOP)) add("stop")
            if (has(PlaybackState.ACTION_PLAY_FROM_MEDIA_ID)) add("playFromMediaId")
            if (has(PlaybackState.ACTION_PLAY_FROM_SEARCH)) add("playFromSearch")
            if (has(PlaybackState.ACTION_SET_RATING)) add("setRating")
        }
    }

    // endregion

    // region Artwork

    /**
     * Encodes the session's artwork off the main thread and publishes it under
     * a content-derived id, so Flutter fetches each image once. The previous
     * image stays until the new one is ready, so identical re-posts (common)
     * don't flicker.
     */
    private fun resolveArtwork(session: TrackedSession) {
        val metadata = session.metadata
        val bitmap = metadata?.let {
            listOf(
                MediaMetadata.METADATA_KEY_ART,
                MediaMetadata.METADATA_KEY_ALBUM_ART,
                MediaMetadata.METADATA_KEY_DISPLAY_ICON,
            ).firstNotNullOfOrNull(it::getBitmap)
        }
        val uri = metadata?.let {
            listOf(
                MediaMetadata.METADATA_KEY_ART_URI,
                MediaMetadata.METADATA_KEY_ALBUM_ART_URI,
                MediaMetadata.METADATA_KEY_DISPLAY_ICON_URI,
            ).firstNotNullOfOrNull { key -> it.getString(key)?.takeIf(String::isNotBlank) }
        }

        if (bitmap == null && uri == null) {
            session.artworkGeneration++
            session.artworkId = null
            session.artworkUrl = null
            session.lastBitmap = null
            session.lastArtworkUri = null
            return
        }
        if (bitmap != null) {
            if (session.lastBitmap?.let { previous -> sameBitmap(previous, bitmap) } == true) return
            session.lastBitmap = bitmap
            session.lastArtworkUri = null
        } else {
            if (uri == session.lastArtworkUri) return
            session.lastBitmap = null
            session.lastArtworkUri = uri
            if (uri!!.startsWith("http://", ignoreCase = true) || uri.startsWith("https://", ignoreCase = true)) {
                session.artworkGeneration++
                session.artworkId = null
                session.artworkUrl = uri
                return
            }
        }

        val generation = ++session.artworkGeneration
        if (io.isShutdown) return
        io.execute {
            val bytes = try {
                if (bitmap != null) encode(bitmap) else decodeUri(Uri.parse(uri))
            } catch (e: Exception) {
                Log.w(TAG, "Could not read artwork of ${session.controller.packageName}", e)
                null
            }
            main.post {
                if (session.artworkGeneration != generation || tracked[session.id] !== session) return@post
                if (bytes == null) {
                    session.artworkId = null
                } else {
                    val id = "${Integer.toHexString(bytes.contentHashCode())}-${bytes.size}"
                    artworkCache.put(id, bytes)
                    session.artworkId = id
                }
                session.artworkUrl = null
                scheduleEmit()
            }
        }
    }

    private fun sameBitmap(a: Bitmap, b: Bitmap): Boolean =
        try {
            a.sameAs(b)
        } catch (e: Exception) {
            false
        }

    private fun encode(source: Bitmap): ByteArray {
        var bitmap = source
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && bitmap.config == Bitmap.Config.HARDWARE) {
            bitmap = bitmap.copy(Bitmap.Config.ARGB_8888, false)
        }
        val longest = maxOf(bitmap.width, bitmap.height)
        if (longest > MAX_ARTWORK_PX) {
            val scale = MAX_ARTWORK_PX.toFloat() / longest
            bitmap = Bitmap.createScaledBitmap(
                bitmap,
                (bitmap.width * scale).toInt().coerceAtLeast(1),
                (bitmap.height * scale).toInt().coerceAtLeast(1),
                true,
            )
        }
        return ByteArrayOutputStream().use { out ->
            val format = if (bitmap.hasAlpha()) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG
            bitmap.compress(format, ARTWORK_JPEG_QUALITY, out)
            out.toByteArray()
        }
    }

    /** Loads `content://`, `android.resource://` and `file://` artwork, downsampled. */
    private fun decodeUri(uri: Uri): ByteArray? {
        val resolver = context.contentResolver
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) } ?: return null
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= MAX_ARTWORK_PX) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val bitmap = resolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, options) }
            ?: return null
        return encode(bitmap)
    }

    // endregion

    private companion object {
        const val TAG = "VeltrixMedia"
        const val EMIT_COALESCE_MS = 32L
        const val MAX_ARTWORK_PX = 640
        const val ARTWORK_JPEG_QUALITY = 90
        const val ARTWORK_CACHE_BYTES = 6 * 1024 * 1024
    }
}

