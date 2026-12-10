package com.aura.mindbodybalance

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class AuraHomeWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val mode = widgetData.getString("aura_mode", "Focus") ?: "Focus"
            val circadian = widgetData.getString("aura_circadian", "Peak Flow") ?: "Peak Flow"
            val playing = widgetData.getBoolean("aura_playing", false)
            val timer = widgetData.getString("aura_timer", "") ?: ""

            val statusText = when {
                timer.isNotEmpty() -> "Playing • $timer"
                playing -> "Playing • Adaptive"
                else -> "Tap to enter"
            }

            val launchIntent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val views = RemoteViews(context.packageName, R.layout.aura_home_widget).apply {
                setTextViewText(R.id.aura_widget_mode, mode)
                setTextViewText(R.id.aura_widget_phase, circadian)
                setTextViewText(R.id.aura_widget_status, statusText)
                setOnClickPendingIntent(R.id.aura_widget_root, pendingIntent)
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
