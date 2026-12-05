package com.manasseh.fihirana_jff.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import com.manasseh.fihirana_jff.R

/** Shows the verse the app resolved for today. Tapping it opens Fihirana. */
class DailyVerseWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(widgetId, buildViews(context))
        }
    }

    private fun buildViews(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_daily_verse)
        val theme = WidgetTheme.of(context)

        // The app's card: paper fill, one hairline, no shadow, and no name of
        // any kind - the reference and the verse are the whole card.
        theme.paintCard(views)
        views.setTextColor(R.id.widget_verse_text, theme.ink)
        views.setOnClickPendingIntent(R.id.widget_root, WidgetData.openApp(context))

        // Android's update period is far too coarse to be a daily schedule, so
        // the text is whatever the app last resolved. The date guard keeps a
        // stale verse from claiming to be today's.
        val storedDate = WidgetData.prefs(context).getString(WidgetData.KEY_VERSE_DATE, null)
        val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US)
            .format(java.util.Date())
        if (storedDate != null && storedDate != today) {
            views.setTextViewText(
                R.id.widget_verse_text,
                context.getString(R.string.widget_daily_verse_stale),
            )
            return views
        }

        val text = WidgetData.prefs(context).getString(WidgetData.KEY_VERSE_TEXT, null)
        val reference = WidgetData.prefs(context).getString(WidgetData.KEY_VERSE_REFERENCE, null)
        // "Salamo 101:2: <verse>": the reference leads the verse on the same
        // line instead of sitting under the card as a label.
        val body = if (text.isNullOrBlank()) {
            context.getString(R.string.widget_daily_verse_empty)
        } else if (reference.isNullOrBlank()) {
            text
        } else {
            "$reference: $text"
        }
        views.setTextViewText(R.id.widget_verse_text, body)
        return views
    }
}
