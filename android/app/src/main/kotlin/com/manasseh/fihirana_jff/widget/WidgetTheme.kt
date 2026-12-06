package com.manasseh.fihirana_jff.widget

import android.content.Context
import android.content.res.Configuration
import android.widget.RemoteViews
import com.manasseh.fihirana_jff.R

/**
 * The app's design tokens, pushed from Flutter.
 *
 * The launcher draws the widgets in its own process, so nothing here can read
 * the Flutter theme. Instead [AppSurfaces] sends its colour roles down the
 * widget channel and they are stored next to the content; a redraw reads them
 * back term by term. Nothing is a literal colour unless Flutter has never run.
 */
internal data class WidgetTheme(
    val paper: Int,
    val ink: Int,
    val ink2: Int,
    val muted: Int,
    val rule: Int,
    val accent: Int,
    val onAccent: Int,
    val accentSoft: Int,
) {

    /** Paints the rounded card: app paper, ruled with the app's hairline. */
    fun paintCard(views: RemoteViews) {
        tint(views, R.id.widget_card_fill, paper)
        tint(views, R.id.widget_card_edge, rule)
    }

    companion object {
        fun of(context: Context): WidgetTheme {
            val prefs = WidgetData.prefs(context)
            val fallback = fallback(context)
            return WidgetTheme(
                paper = prefs.getInt(WidgetData.KEY_DESIGN_PAPER, fallback.paper),
                ink = prefs.getInt(WidgetData.KEY_DESIGN_INK, fallback.ink),
                ink2 = prefs.getInt(WidgetData.KEY_DESIGN_INK2, fallback.ink2),
                muted = prefs.getInt(WidgetData.KEY_DESIGN_MUTED, fallback.muted),
                rule = prefs.getInt(WidgetData.KEY_DESIGN_RULE, fallback.rule),
                accent = prefs.getInt(WidgetData.KEY_DESIGN_ACCENT, fallback.accent),
                onAccent = prefs.getInt(WidgetData.KEY_DESIGN_ON_ACCENT, fallback.onAccent),
                accentSoft = prefs.getInt(WidgetData.KEY_DESIGN_ACCENT_SOFT, fallback.accentSoft),
            )
        }

        // Used only until the app has pushed its palette: the design system's
        // default paper and ink for the current system appearance.
        private fun fallback(context: Context): WidgetTheme {
            val night = (context.resources.configuration.uiMode and
                Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
            return if (night) {
                WidgetTheme(
                    paper = 0xFF121212.toInt(),
                    ink = 0xFFE6E1E5.toInt(),
                    ink2 = 0xFFC7C5C9.toInt(),
                    muted = 0xFFA6A3A8.toInt(),
                    rule = 0xFF33353A.toInt(),
                    accent = 0xFF7FB3E8.toInt(),
                    onAccent = 0xFF00325A.toInt(),
                    accentSoft = 0xFF1F3245.toInt(),
                )
            } else {
                WidgetTheme(
                    paper = 0xFFFFFFFF.toInt(),
                    ink = 0xFF1C1B1F.toInt(),
                    ink2 = 0xFF44474E.toInt(),
                    muted = 0xFF6F7278.toInt(),
                    rule = 0xFFE2E2E5.toInt(),
                    accent = 0xFF1976D2.toInt(),
                    onAccent = 0xFFFFFFFF.toInt(),
                    accentSoft = 0xFFD8E7FA.toInt(),
                )
            }
        }

        /** ImageView has no background tint through RemoteViews; a colour
         *  filter tints the shape that is drawn as the image instead, which
         *  keeps the corner radius. */
        fun tint(views: RemoteViews, viewId: Int, color: Int) {
            views.setInt(viewId, "setColorFilter", color)
        }
    }
}
