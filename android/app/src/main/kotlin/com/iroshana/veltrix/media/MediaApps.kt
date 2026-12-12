package com.iroshana.veltrix.media

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.provider.Settings
import java.io.ByteArrayOutputStream

/**
 * Finds, labels and launches media apps (Spotify, YouTube Music, FM radio,
 * any app exposing a MediaBrowserService) and opens related system screens.
 *
 * Package visibility (Android 11+) comes from the `<queries>` block in the
 * manifest: launcher activities, media browser services and play-from-search.
 */
class MediaApps(val context: Context) {
    private val packageManager: PackageManager = context.packageManager
    private val labels = HashMap<String, String>()

    /** Human-readable app name; system Bluetooth audio gets a clear name. */
    fun label(packageName: String): String = labels.getOrPut(packageName) {
        if (packageName in BLUETOOTH_PACKAGES) return@getOrPut "Bluetooth audio"
        try {
            val info = packageManager.getApplicationInfo(packageName, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (e: PackageManager.NameNotFoundException) {
            packageName.substringAfterLast('.').replaceFirstChar(Char::uppercase)
        }
    }

    /**
     * Installed apps among [candidates], followed by every other app that
     * exposes a MediaBrowserService (i.e. is a media app). Each entry:
     * `{package, label, icon (PNG bytes), launchable, candidate}`.
     */
    fun list(candidates: List<String>): List<Map<String, Any?>> {
        val browsers = packageManager
            .queryIntentServices(Intent(MEDIA_BROWSER_SERVICE), 0)
            .map { it.serviceInfo.packageName }
        val seen = LinkedHashSet<String>()
        return (candidates + browsers)
            .filter { it != context.packageName && seen.add(it) }
            .mapNotNull { packageName -> describe(packageName, candidate = packageName in candidates) }
    }

    fun launch(packageName: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(packageName)
            ?: packageManager.getLeanbackLaunchIntentForPackage(packageName)
            ?: return false
        return startActivity(intent)
    }

    /** Opens the app's store page (Play Store, or the web if no store app). */
    fun openStore(packageName: String): Boolean =
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$packageName"))) ||
            startActivity(
                Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$packageName")),
            )

    fun openBluetoothSettings(): Boolean =
        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS)) ||
            startActivity(Intent(Settings.ACTION_WIRELESS_SETTINGS))

    /** Starting an activity from the application context needs a new task. */
    fun startActivity(intent: Intent): Boolean = try {
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: ActivityNotFoundException) {
        false
    } catch (e: SecurityException) {
        false
    }

    private fun describe(packageName: String, candidate: Boolean): Map<String, Any?>? {
        val info = try {
            packageManager.getApplicationInfo(packageName, 0)
        } catch (e: PackageManager.NameNotFoundException) {
            return null
        }
        if (!info.enabled) return null
        val launchable = packageManager.getLaunchIntentForPackage(packageName) != null ||
            packageManager.getLeanbackLaunchIntentForPackage(packageName) != null
        return mapOf(
            "package" to packageName,
            "label" to label(packageName),
            "icon" to iconPng(packageManager.getApplicationIcon(info)),
            "launchable" to launchable,
            "candidate" to candidate,
        )
    }

    private fun iconPng(drawable: Drawable): ByteArray? = try {
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, ICON_PX, ICON_PX, true)
        } else {
            Bitmap.createBitmap(ICON_PX, ICON_PX, Bitmap.Config.ARGB_8888).also {
                drawable.setBounds(0, 0, ICON_PX, ICON_PX)
                drawable.draw(Canvas(it))
            }
        }
        ByteArrayOutputStream().use { out ->
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            out.toByteArray()
        }
    } catch (e: Exception) {
        null
    }

    private companion object {
        const val MEDIA_BROWSER_SERVICE = "android.media.browse.MediaBrowserService"
        const val ICON_PX = 144

        /** The system Bluetooth stack owns the A2DP-sink / AVRCP session. */
        val BLUETOOTH_PACKAGES = setOf("com.android.bluetooth", "com.google.android.bluetooth")
    }
}
