package com.nihal.lockfeed

import android.content.Context
import android.os.Build
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * A short, user-started recording of what the Reels counter sees (view IDs, sizes, list positions
 * and decisions; never text or images), so a user can share it when the counter misbehaves on
 * their phone. Kept in memory only and capped.
 */
object ReelDiag {
    private const val MAX_LINES = 8000
    private val lines = ArrayDeque<String>()
    private val fmt = SimpleDateFormat("HH:mm:ss.SSS", Locale.US)

    @Volatile var until = 0L
        private set

    val on get() = System.currentTimeMillis() < until

    @Synchronized
    fun start(seconds: Int) {
        lines.clear()
        until = System.currentTimeMillis() + seconds * 1000L
        lines.addLast("recording started ${fmt.format(Date())} for ${seconds}s")
    }

    @Synchronized
    fun log(line: String) {
        if (!on) return
        if (lines.size >= MAX_LINES) lines.removeFirst()
        lines.addLast("${fmt.format(Date())} $line")
    }

    @Synchronized
    fun report(context: Context): String {
        val pm = context.packageManager
        fun ver(pkg: String) = try {
            pm.getPackageInfo(pkg, 0).versionName ?: "?"
        } catch (_: Exception) {
            "not installed"
        }
        val store = LockStore.get(context)
        val head = listOf(
            "LockFeed reels test",
            "phone: ${Build.MANUFACTURER} ${Build.MODEL} (Android ${Build.VERSION.RELEASE}, SDK ${Build.VERSION.SDK_INT})",
            "instagram: ${ver("com.instagram.android")}  youtube: ${ver("com.google.android.youtube")}",
            "service running: ${UsageLockService.instance != null}  counter on: ${store.reelsOn}  pill on: ${store.islandOn}",
            "reels today: ${store.reelsToday()}  last method: ${store.reelStatus()["tier"] ?: "none yet"}",
            "---",
        )
        return (head + lines).joinToString("\n")
    }
}
