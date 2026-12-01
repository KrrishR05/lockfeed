package com.nihal.lockfeed

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * A gentle notification when the Reels/Shorts count gets very high (100, 300, 500, 1,000 and then every
 * 500 reels in a day). Replaces the previous one instead of stacking, and follows the nudges setting:
 * if the user turned nudges off, this stays silent too.
 */
object ReelAlerts {
    private const val CHANNEL = "reel_alerts"
    private const val ID = 2200

    /** Time version (Buddy counts minutes now): "2 h of scrolling today". */
    fun postTime(context: Context, minutes: Int, exam: String?) =
        notify(context, BuddyLines.notificationTitle(minutes), BuddyLines.notificationBody(minutes, exam))

    fun post(context: Context, count: Int) =
        notify(context, "${ReelMilestones.fmt(count)} reels today", ReelMilestones.notificationBody(count))

    private fun notify(context: Context, title: String, body: String) {
        if (LockStore.get(context).nudges <= 0) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 24 && !nm.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Reel alerts", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "A heads-up when you have spent a lot of time scrolling in a day"
                }
            )
        }
        val open = PendingIntent.getActivity(
            context,
            2,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        val n = builder
            .setSmallIcon(R.drawable.ic_stat_lockfeed)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        nm.notify(ID, n)
    }
}

/** Notices about the user's plan (Pro ended, apps to choose). Always shown if notifications are allowed. */
object PlanAlerts {
    private const val CHANNEL = "plan"
    private const val ID = 2300

    fun post(context: Context, title: String, body: String) {
        if (title.isEmpty()) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 24 && !nm.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Your plan", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "When Pro or the free month ends, and what changes"
                }
            )
        }
        val open = PendingIntent.getActivity(
            context,
            3,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        nm.notify(
            ID,
            builder
                .setSmallIcon(R.drawable.ic_stat_lockfeed)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }
}

/**
 * The lock was stopped (battery saver, "Active apps > Stop", Android refusing a background start) and couldn't be
 * started again from the background. Tapping opens LockFeed, which starts it. Cleared when the lock runs again.
 */
object LockOffAlert {
    private const val CHANNEL = "lock_off"
    private const val ID = 2400

    fun post(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 24 && !nm.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Lock stopped", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "When your phone stops LockFeed's lock and it needs a tap to start again"
                }
            )
        }
        val open = PendingIntent.getActivity(
            context, 4,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        val body = "Your phone stopped the lock, so locked apps open without a question. Tap to turn it back on."
        nm.notify(
            ID,
            builder.setSmallIcon(R.drawable.ic_stat_lockfeed)
                .setContentTitle("LockFeed is off")
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    fun clear(context: Context) {
        (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(ID)
    }
}
