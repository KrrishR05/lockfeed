package com.nihal.lockfeed

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.TextUtils
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/** Method channel shared by the main app engine and the gate engine. */
class NativeBridge(private val context: Context, private val isGate: Boolean) :
    MethodChannel.MethodCallHandler {

    private val store = LockStore.get(context)
    private val main = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInstalledApps" -> background(result) { installedApps() }
            "getAppIcon" -> {
                val pkg = call.argument<String>("package") ?: return result.success(null)
                val size = call.argument<Int>("size") ?: 96
                background(result) { appIcon(pkg, size) }
            }
            "getAppLabel" -> result.success(LockActivity.labelFor(context, call.argument<String>("package") ?: ""))
            "getLockedApps" -> result.success(store.lockedApps.toList())
            "setLockedApps" -> {
                store.lockedApps = (call.argument<List<String>>("apps") ?: emptyList()).toSet()
                configChanged()
                result.success(true)
            }
            "getConfig" -> result.success(
                mapOf(
                    "enabled" to store.enabled,
                    "unlockMinutes" to store.unlockMinutes,
                    "scheduleEnabled" to store.scheduleEnabled,
                    "scheduleStart" to store.scheduleStart,
                    "scheduleEnd" to store.scheduleEnd,
                    "dailySummary" to store.dailySummary,
                    "nudges" to store.nudges,
                    "strict" to store.strict,
                    "detoxUntil" to store.detoxUntil,
                    "relockOnLeave" to store.relockOnLeave,
                    "detoxAll" to store.detoxAll,
                    "reelsOn" to store.reelsOn,
                    "islandOn" to store.islandOn,
                    "limits" to store.limits,
                    "buddyTone" to store.buddyTone,
                    "detoxHard" to store.detoxHard,
                )
            )
            "limitInfo" -> result.success(store.limitInfo(call.argument<String>("package") ?: ""))
            "addLimitExtra" -> {
                val pkg = call.argument<String>("package") ?: ""
                store.addLimitExtra(pkg, call.argument<Int>("minutes") ?: 0)
                result.success(true)
            }
            "scrollMinutesToday" -> result.success(store.scrollMinutesToday())
            "setConfig" -> {
                call.argument<Boolean>("enabled")?.let { store.enabled = it }
                call.argument<Int>("unlockMinutes")?.let { store.unlockMinutes = it }
                call.argument<Boolean>("scheduleEnabled")?.let { store.scheduleEnabled = it }
                call.argument<Int>("scheduleStart")?.let { store.scheduleStart = it }
                call.argument<Int>("scheduleEnd")?.let { store.scheduleEnd = it }
                call.argument<Boolean>("dailySummary")?.let {
                    store.nudges = if (it) 1 else 0
                    DailySummary.schedule(context)
                }
                call.argument<Int>("nudges")?.let {
                    store.nudges = it
                    DailySummary.schedule(context)
                }
                call.argument<Boolean>("strict")?.let { store.strict = it }
                call.argument<Boolean>("relockOnLeave")?.let { store.relockOnLeave = it }
                call.argument<Boolean>("detoxAll")?.let { store.detoxAll = it }
                call.argument<Boolean>("reelsOn")?.let { store.reelsOn = it }
                call.argument<Boolean>("islandOn")?.let { store.islandOn = it }
                call.argument<Int>("buddyTone")?.let { store.buddyTone = it }
                call.argument<Boolean>("detoxHard")?.let { store.detoxHard = it }
                call.argument<Map<String, Any?>>("limits")?.let { m ->
                    store.limits = m.mapNotNull { (k, v) -> (v as? Number)?.toInt()?.let { k to it } }.toMap()
                }
                call.argument<Number>("detoxUntil")?.let {
                    store.detoxUntil = it.toLong()
                    // Starting a detox cancels any open unlocks right away.
                    if (store.inDetox) store.revokeAll()
                    LockWidget.refresh(context)
                }
                configChanged()
                result.success(true)
            }
            // "The lock is set up": Usage access + Display over other apps (no Accessibility since 1.9.9).
            "isAccessibilityEnabled" -> result.success(UsageLockService.ready(context))
            // Set up is not the same as running: some phones stop background services.
            "serviceAlive" -> {
                UsageLockService.ensure(context)
                if (UsageLockService.instance != null || !UsageLockService.ready(context)) {
                    result.success(UsageLockService.instance != null)
                } else {
                    main.postDelayed({ result.success(UsageLockService.instance != null) }, 1500)
                }
            }
            // Opens the next permission the lock still needs.
            "openAccessibilitySettings" -> {
                openLockPermission()
                result.success(true)
            }
            "lockPermissions" -> result.success(
                mapOf("usage" to UsageLockService.hasUsageAccess(context), "overlay" to UsageLockService.canDrawOver(context))
            )
            "openUsageAccess" -> {
                openUsageAccess()
                result.success(true)
            }
            "openOverlaySettings" -> {
                openOverlay()
                result.success(true)
            }
            // The optional exact Reels counter (Accessibility).
            // The optional Accessibility counter is gone (Google Pay blocks apps that use Accessibility).
            "exactCounterEnabled" -> result.success(false)
            "openExactCounter" -> result.success(true)
            "openBatterySettings" -> {
                openSettings(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                result.success(true)
            }
            "openAppSettings" -> {
                openSettings(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}"))
                )
                result.success(true)
            }
            "grantUnlock" -> {
                val pkg = call.argument<String>("package")
                if (pkg != null) {
                    store.grantUnlock(pkg, call.argument<Int>("minutes") ?: store.unlockMinutes)
                    configChanged()
                }
                result.success(true)
            }
            "revokeUnlocks" -> {
                store.revokeAll()
                result.success(true)
            }
            "getLockTarget" -> {
                val pkg = LockActivity.target
                result.success(
                    if (pkg == null) null else mapOf("package" to pkg, "label" to LockActivity.labelFor(context, pkg))
                )
            }
            "closeGate" -> {
                val open = call.argument<Boolean>("openApp") ?: false
                val pkg = LockActivity.target
                if (!open || pkg == null) goHome()
                LockActivity.target = null
                LockActivity.finishGate()
                BlockOverlay.closeActive()
                // The app is usually still open under the quiz, on the post or video a link opened.
                // A launcher start would reset it to its home screen, so only start it if it's gone.
                if (open && pkg != null) {
                    main.postDelayed({
                        if (UsageLockService.instance?.foregroundPackage != pkg) launch(pkg)
                    }, 1500)
                }
                result.success(true)
            }
            "launchApp" -> {
                result.success(launch(call.argument<String>("package") ?: ""))
            }
            "isGate" -> result.success(isGate)
            "setPinResetAt" -> {
                store.pinResetAt = call.argument<Number>("at")?.toLong() ?: 0L
                configChanged()
                result.success(true)
            }
            "setPinGuard" -> {
                store.pinGuard = call.argument<Boolean>("on") ?: false
                configChanged()
                result.success(true)
            }
            "notify" -> {
                PlanAlerts.post(context, call.argument<String>("title") ?: "", call.argument<String>("body") ?: "")
                result.success(true)
            }
            "openNotificationSettings" -> {
                try {
                    val i = if (android.os.Build.VERSION.SDK_INT >= 26) {
                        Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, context.packageName)
                    } else {
                        Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:${context.packageName}"))
                    }
                    context.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                } catch (_: Exception) {
                }
                result.success(true)
            }
            "notificationsAllowed" -> {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
                result.success(android.os.Build.VERSION.SDK_INT < 24 || nm.areNotificationsEnabled())
            }
            "previewDailySummary" -> {
                DailySummary.show(context, call.argument<Int>("slot") ?: 3)
                result.success(true)
            }
            "getUsage" -> {
                val days = call.argument<Int>("days") ?: 7
                result.success(store.usage(days).mapValues { (_, apps) -> apps.mapValues { it.value } })
            }
            "getReels" -> result.success(store.reels(call.argument<Int>("days") ?: 7))
            "reelStatus" -> result.success(store.reelStatus())
            "getHours" -> result.success(store.hours(call.argument<String>("kind") ?: "reels", call.argument<Int>("days") ?: 14))
            "diagStart" -> {
                ReelDiag.start(call.argument<Int>("seconds") ?: 90)
                result.success(true)
            }
            "diagReport" -> result.success(ReelDiag.report(context))
            "oemInfo" -> result.success(Oem.info(context))
            "clearLockWasOff" -> {
                LockStore.get(context).lockWasOffAt = 0L
                result.success(null)
            }
            "openOem" -> {
                when (call.argument<String>("page")) {
                    "popup" -> Oem.openPopupPermission(context)
                    "autostart" -> Oem.openAutostart(context)
                    else -> Oem.openBattery(context)
                }
                result.success(true)
            }
            "updateWidget" -> {
                LockWidget.refresh(context)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        executor.execute {
            val value = try {
                work()
            } catch (e: Exception) {
                null
            }
            main.post { result.success(value) }
        }
    }

    private fun installedApps(): List<Map<String, Any>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val seen = HashSet<String>()
        val never = neverLockable(context)
        return pm.queryIntentActivities(intent, 0)
            .mapNotNull { info ->
                val pkg = info.activityInfo.packageName
                // Ignored by the lock (the Google app doubles as Assistant): listing it would be a lock that never asks.
                if (pkg == context.packageName || pkg in never || pkg in UsageLockService.BASE_IGNORED ||
                    !seen.add(pkg)
                ) return@mapNotNull null
                mapOf(
                    "package" to pkg,
                    "label" to info.loadLabel(pm).toString(),
                )
            }
            .sortedBy { (it["label"] as String).lowercase() }
    }

    private fun appIcon(pkg: String, size: Int): ByteArray? {
        val drawable = context.packageManager.getApplicationIcon(pkg)
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(canvas)
        val out = ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.PNG, 100, out)
        bmp.recycle()
        return out.toByteArray()
    }

    private fun launch(pkg: String): Boolean {
        val intent = context.packageManager.getLaunchIntentForPackage(pkg) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun goHome() {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(home)
        } catch (_: Exception) {
        }
    }

    private fun hint(text: String) {
        main.postDelayed({
            quietly("makeText") { android.widget.Toast.makeText(context, text, android.widget.Toast.LENGTH_LONG).show() }
        }, 700)
    }

    private fun configChanged() {
        UsageLockService.instance?.onConfigChanged()
    }

    private var returnToken = 0

    // Display over other apps first: once it's on, LockFeed may bring itself back from Settings, so both steps
    // return to the app by themselves (people got stuck in Settings not knowing to press Back).
    private fun openLockPermission() {
        when {
            !UsageLockService.canDrawOver(context) -> openOverlay()
            !UsageLockService.hasUsageAccess(context) -> openUsageAccess()
            else -> UsageLockService.ensure(context)
        }
    }

    /** Polls until [granted] (up to 90 s), then brings LockFeed back to the front. A new call replaces the old one. */
    private fun returnWhen(granted: () -> Boolean) {
        val until = android.os.SystemClock.elapsedRealtime() + 90_000L
        val token = ++returnToken
        val check = object : Runnable {
            override fun run() {
                if (token != returnToken) return
                if (granted()) {
                    try {
                        context.startActivity(
                            Intent(context, MainActivity::class.java).addFlags(
                                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_SINGLE_TOP
                            )
                        )
                    } catch (_: Exception) {
                    }
                    UsageLockService.ensure(context)
                    return
                }
                if (android.os.SystemClock.elapsedRealtime() < until) main.postDelayed(this, 500)
            }
        }
        main.postDelayed(check, 800)
    }

    private fun openUsageAccess() {
        // Android 10+ can open LockFeed's own row directly on many phones; the list otherwise.
        try {
            context.startActivity(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, Uri.parse("package:${context.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: Exception) {
            openSettings(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
        }
        hint("Find LockFeed and switch on “Permit usage access”")
        if (!UsageLockService.hasUsageAccess(context)) returnWhen { UsageLockService.hasUsageAccess(context) }
    }

    private fun openOverlay() {
        try {
            context.startActivity(
                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:${context.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: Exception) {
            openSettings(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION))
        }
        hint("Switch on “Allow display over other apps”")
        if (!UsageLockService.canDrawOver(context)) returnWhen { UsageLockService.canDrawOver(context) }
    }

    private fun openSettings(intent: Intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            context.startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    companion object {
        const val CHANNEL = "lockfeed/native"
        private val executor = Executors.newFixedThreadPool(2)

        /**
         * Apps that must never sit behind a quiz: every home screen (a quiz on each Home press would trap
         * the user) and the phone dialer (emergency calls).
         */
        fun neverLockable(context: Context): Set<String> {
            val pm = context.packageManager
            val set = mutableSetOf<String>()
            fun add(i: Intent) = try {
                pm.queryIntentActivities(i, 0).forEach { set.add(it.activityInfo.packageName) }
            } catch (_: Exception) {
            }
            add(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME))
            add(Intent(Intent.ACTION_DIAL))
            try {
                (context.getSystemService(Context.TELECOM_SERVICE) as android.telecom.TelecomManager)
                    .defaultDialerPackage?.let { set.add(it) }
            } catch (_: Exception) {
            }
            set.remove(context.packageName)
            // Settings registers a fallback home screen; it stays guardable by the parent PIN.
            set.removeAll(LockStore.PIN_GUARDED)
            return set
        }
    }
}
