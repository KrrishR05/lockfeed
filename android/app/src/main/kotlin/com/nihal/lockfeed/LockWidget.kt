package com.nihal.lockfeed

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Home-screen widget: Brain Score, streak and time saved today. */
class LockWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { manager.updateAppWidget(it, views(context)) }
    }

    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, LockWidget::class.java))
            if (ids.isNotEmpty()) ids.forEach { manager.updateAppWidget(it, views(context)) }
        }

        private fun views(context: Context): RemoteViews {
            val (day, streak, brain10) = DailySummary.stats(context)
            val v = RemoteViews(context.packageName, R.layout.widget_lockfeed)
            v.setTextViewText(R.id.widget_brain, (brain10 / 10).toString())
            v.setTextViewText(R.id.widget_streak, streak.toString())
            val saved = day.exits * 10
            v.setTextViewText(R.id.widget_saved, if (saved < 60) "${saved}m" else "${saved / 60}h ${saved % 60}m")
            val store = LockStore.get(context)
            val status = when {
                store.inDetox -> "Detox on"
                !store.enabled -> "Paused"
                else -> "${day.correct} right today"
            }
            v.setTextViewText(R.id.widget_status, status)
            val open = PendingIntent.getActivity(
                context,
                3,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            v.setOnClickPendingIntent(R.id.widget_root, open)
            return v
        }
    }
}
