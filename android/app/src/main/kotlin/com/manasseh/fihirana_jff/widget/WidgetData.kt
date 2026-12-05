package com.manasseh.fihirana_jff.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import com.manasseh.fihirana_jff.MainActivity

/**
 * The bridge between the Flutter app and the two home screen widgets.
 *
 * Flutter never touches the widget views: it writes the current verse or
 * playback snapshot here, and the providers re-read it whenever Android asks
 * for a redraw. Keeping the data in one preferences file means a widget added
 * long after the app last ran still shows the last known content.
 */
internal object WidgetData {

    const val PREFS_NAME = "fihirana_widgets"

    const val KEY_VERSE_TEXT = "daily_verse_text"
    const val KEY_VERSE_REFERENCE = "daily_verse_reference"
    const val KEY_VERSE_DATE = "daily_verse_date"

    const val KEY_NOW_TITLE = "now_playing_title"
    const val KEY_NOW_SUBTITLE = "now_playing_subtitle"
    const val KEY_NOW_ACTIVE = "now_playing_active"
    const val KEY_NOW_IS_PLAYING = "now_playing_is_playing"
    const val KEY_NOW_CAN_PREVIOUS = "now_playing_can_previous"
    const val KEY_NOW_CAN_NEXT = "now_playing_can_next"

    // The app's design tokens, so a widget is drawn in the palette the user
    // picked in Settings rather than in a colour of its own.
    const val KEY_DESIGN_PAPER = "design_paper"
    const val KEY_DESIGN_INK = "design_ink"
    const val KEY_DESIGN_INK2 = "design_ink2"
    const val KEY_DESIGN_MUTED = "design_muted"
    const val KEY_DESIGN_RULE = "design_rule"
    const val KEY_DESIGN_ACCENT = "design_accent"
    const val KEY_DESIGN_ON_ACCENT = "design_on_accent"
    const val KEY_DESIGN_ACCENT_SOFT = "design_accent_soft"

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveDesign(context: Context, tokens: Map<String, Int>) {
        val editor = prefs(context).edit()
        tokens["paper"]?.let { editor.putInt(KEY_DESIGN_PAPER, it) }
        tokens["ink"]?.let { editor.putInt(KEY_DESIGN_INK, it) }
        tokens["ink2"]?.let { editor.putInt(KEY_DESIGN_INK2, it) }
        tokens["muted"]?.let { editor.putInt(KEY_DESIGN_MUTED, it) }
        tokens["rule"]?.let { editor.putInt(KEY_DESIGN_RULE, it) }
        tokens["accent"]?.let { editor.putInt(KEY_DESIGN_ACCENT, it) }
        tokens["onAccent"]?.let { editor.putInt(KEY_DESIGN_ON_ACCENT, it) }
        tokens["accentSoft"]?.let { editor.putInt(KEY_DESIGN_ACCENT_SOFT, it) }
        editor.apply()
        refresh(context)
    }

    fun saveDailyVerse(context: Context, text: String, reference: String, date: String) {
        prefs(context).edit()
            .putString(KEY_VERSE_TEXT, text)
            .putString(KEY_VERSE_REFERENCE, reference)
            .putString(KEY_VERSE_DATE, date)
            .apply()
        refresh(context)
    }

    fun saveNowPlaying(
        context: Context,
        title: String,
        subtitle: String,
        isPlaying: Boolean,
        canPrevious: Boolean,
        canNext: Boolean,
    ) {
        prefs(context).edit()
            .putString(KEY_NOW_TITLE, title)
            .putString(KEY_NOW_SUBTITLE, subtitle)
            .putBoolean(KEY_NOW_ACTIVE, true)
            .putBoolean(KEY_NOW_IS_PLAYING, isPlaying)
            .putBoolean(KEY_NOW_CAN_PREVIOUS, canPrevious)
            .putBoolean(KEY_NOW_CAN_NEXT, canNext)
            .apply()
        refresh(context)
    }

    fun clearNowPlaying(context: Context) {
        prefs(context).edit()
            .putBoolean(KEY_NOW_ACTIVE, false)
            .putBoolean(KEY_NOW_IS_PLAYING, false)
            .apply()
        refresh(context)
    }

    /** Ask Android to redraw every instance of both widgets. */
    fun refresh(context: Context) {
        redraw(context, DailyVerseWidgetProvider::class.java)
        redraw(context, NowPlayingWidgetProvider::class.java)
    }

    private fun redraw(context: Context, provider: Class<out AppWidgetProvider>) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val ids = manager.getAppWidgetIds(ComponentName(context, provider))
        if (ids.isEmpty()) return
        val intent = Intent(context, provider).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        }
        context.sendBroadcast(intent)
    }

    /** Tapping a widget brings the app forward instead of starting a new task. */
    fun openApp(context: Context): PendingIntent {
        return pendingIntentFor(context, openPlayer = false, requestCode = 0)
    }

    /** Tapping the now playing widget opens the player, not the home screen. */
    fun openPlayer(context: Context): PendingIntent {
        return pendingIntentFor(context, openPlayer = true, requestCode = 10)
    }

    private fun pendingIntentFor(
        context: Context,
        openPlayer: Boolean,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (openPlayer) putExtra(EXTRA_OPEN_PLAYER, true)
        }
        return PendingIntent.getActivity(context, requestCode, intent, immutableFlags())
    }

    /**
     * Asks the launcher to place the daily verse widget, which is the closest
     * Android offers to asking the user directly. Launchers without the API
     * simply return false and the widget stays in the picker.
     */
    fun requestPinDailyVerse(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(context) ?: return false
        if (!manager.isRequestPinAppWidgetSupported) return false
        return manager.requestPinAppWidget(
            ComponentName(context, DailyVerseWidgetProvider::class.java),
            null,
            null,
        )
    }

    /** A media button command routed to the app's audio session. */
    fun mediaCommand(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, NowPlayingWidgetProvider::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(context, requestCode, intent, immutableFlags())
    }

    /** Read by [MainActivity] so a widget tap can land on the player screen. */
    const val EXTRA_OPEN_PLAYER = "com.manasseh.fihirana_jff.EXTRA_OPEN_PLAYER"

    // PendingIntents must opt into mutability on Android 12+, but the flag that
    // names it only exists from Marshmallow.
    private fun immutableFlags(): Int =
        PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
}
