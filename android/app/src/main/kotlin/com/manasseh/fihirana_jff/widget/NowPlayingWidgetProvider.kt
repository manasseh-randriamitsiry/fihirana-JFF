package com.manasseh.fihirana_jff.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import com.manasseh.fihirana_jff.R

/**
 * Mirrors the current hymn and its transport controls.
 *
 * The controls are the app's own: bare previous/next icons in the resting ink
 * and one filled accent target for play/pause, spaced by the same ladder the
 * player uses. The buttons do not touch the player directly - they send media
 * keys, which is the same path Android's media notification uses.
 */
class NowPlayingWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(widgetId, buildViews(context))
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_TOGGLE -> togglePlayback(context)
            ACTION_PREVIOUS -> sendMediaKey(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS)
            ACTION_NEXT -> sendMediaKey(context, KeyEvent.KEYCODE_MEDIA_NEXT)
        }
    }

    // The app pushes the real state right after the audio session reacts, but
    // that round trip is not instant; flipping the stored flag here makes the
    // button respond on the same tap.
    private fun togglePlayback(context: Context) {
        val prefs = WidgetData.prefs(context)
        val wasPlaying = prefs.getBoolean(WidgetData.KEY_NOW_IS_PLAYING, false)
        prefs.edit().putBoolean(WidgetData.KEY_NOW_IS_PLAYING, !wasPlaying).apply()
        sendMediaKey(
            context,
            if (wasPlaying) KeyEvent.KEYCODE_MEDIA_PAUSE else KeyEvent.KEYCODE_MEDIA_PLAY,
        )
        WidgetData.refresh(context)
    }

    private fun sendMediaKey(context: Context, keyCode: Int) {
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            setClassName(context, AUDIO_SERVICE_MEDIA_BUTTON_RECEIVER)
            putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        }
        context.sendBroadcast(intent)
    }

    private fun buildViews(context: Context): RemoteViews {
        val prefs = WidgetData.prefs(context)
        val theme = WidgetTheme.of(context)
        val views = RemoteViews(context.packageName, R.layout.widget_now_playing)
        val active = prefs.getBoolean(WidgetData.KEY_NOW_ACTIVE, false)
        val isPlaying = prefs.getBoolean(WidgetData.KEY_NOW_IS_PLAYING, false)

        theme.paintCard(views)
        views.setTextColor(R.id.widget_now_title, theme.ink)
        views.setTextColor(R.id.widget_now_subtitle, theme.muted)

        // A filled target is the accent itself, the two plain ones rest in the
        // secondary ink - exactly how AppIconButton draws them in the player.
        WidgetTheme.tint(views, R.id.widget_now_toggle_background, theme.accent)
        WidgetTheme.tint(views, R.id.widget_now_toggle, theme.onAccent)
        WidgetTheme.tint(views, R.id.widget_now_previous, theme.ink2)
        WidgetTheme.tint(views, R.id.widget_now_next, theme.ink2)

        val title = prefs.getString(WidgetData.KEY_NOW_TITLE, null)
        val subtitle = prefs.getString(WidgetData.KEY_NOW_SUBTITLE, null)

        views.setTextViewText(
            R.id.widget_now_title,
            if (active && !title.isNullOrBlank()) {
                title
            } else {
                context.getString(R.string.widget_now_playing_idle)
            },
        )
        views.setTextViewText(
            R.id.widget_now_subtitle,
            when {
                active && !subtitle.isNullOrBlank() -> subtitle
                active -> ""
                else -> context.getString(R.string.widget_now_playing_hint)
            },
        )

        // The whole card opens the player, not just the text block: a tap
        // anywhere on the widget should land on the player screen.
        android.util.Log.d("FihWidget", "now playing buildViews active=$active playing=$isPlaying")
        views.setOnClickPendingIntent(R.id.widget_now_root, WidgetData.openPlayer(context))
        views.setOnClickPendingIntent(R.id.widget_now_info, WidgetData.openPlayer(context))
        views.setOnClickPendingIntent(
            R.id.widget_now_toggle_button,
            WidgetData.mediaCommand(context, ACTION_TOGGLE, 1),
        )
        views.setOnClickPendingIntent(
            R.id.widget_now_previous,
            WidgetData.mediaCommand(context, ACTION_PREVIOUS, 2),
        )
        views.setOnClickPendingIntent(
            R.id.widget_now_next,
            WidgetData.mediaCommand(context, ACTION_NEXT, 3),
        )

        views.setImageViewResource(
            R.id.widget_now_toggle,
            if (isPlaying && active) R.drawable.ic_pause else R.drawable.ic_play,
        )
        views.setViewVisibility(
            R.id.widget_now_previous,
            if (active && prefs.getBoolean(WidgetData.KEY_NOW_CAN_PREVIOUS, false)) {
                View.VISIBLE
            } else {
                View.INVISIBLE
            },
        )
        views.setViewVisibility(
            R.id.widget_now_next,
            if (active && prefs.getBoolean(WidgetData.KEY_NOW_CAN_NEXT, false)) {
                View.VISIBLE
            } else {
                View.INVISIBLE
            },
        )
        return views
    }

    companion object {
        const val ACTION_TOGGLE = "com.manasseh.fihirana_jff.widget.TOGGLE"
        const val ACTION_PREVIOUS = "com.manasseh.fihirana_jff.widget.PREVIOUS"
        const val ACTION_NEXT = "com.manasseh.fihirana_jff.widget.NEXT"

        // Registered by audio_service in the manifest; it forwards the key to
        // the running media session.
        private const val AUDIO_SERVICE_MEDIA_BUTTON_RECEIVER =
            "com.ryanheise.audioservice.MediaButtonReceiver"
    }
}
