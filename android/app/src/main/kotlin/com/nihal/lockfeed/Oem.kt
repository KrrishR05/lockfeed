package com.nihal.lockfeed

import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings

/**
 * Phone-maker quirks. Xiaomi/Redmi/POCO (MIUI/HyperOS) block apps from opening screens in the
 * background unless "Display pop-up windows while running in the background" is allowed, and
 * often kill background services unless Autostart is on.
 */
object Oem {
    private val brand = (Build.MANUFACTURER + " " + Build.BRAND).lowercase()

    val isXiaomi get() = listOf("xiaomi", "redmi", "poco").any { it in brand }
    val isOppoFamily get() = listOf("oppo", "realme", "oneplus").any { it in brand }
    val isVivo get() = "vivo" in brand || "iqoo" in brand
    val name: String get() = Build.MANUFACTURER.replaceFirstChar { it.uppercase() }

    /** MIUI's hidden app-op 10021 = start activities from background. null if unknown. */
    fun backgroundPopupAllowed(context: Context): Boolean? = miuiOp(context, 10021)

    /** MIUI's hidden app-op 10008 = Autostart. null if unknown. */
    fun autostartAllowed(context: Context): Boolean? = miuiOp(context, 10008)

    private fun miuiOp(context: Context, op: Int): Boolean? {
        if (!isXiaomi) return null
        return try {
            val ops = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val m = AppOpsManager::class.java.getMethod(
                "checkOpNoThrow", Int::class.javaPrimitiveType, Int::class.javaPrimitiveType, String::class.java,
            )
            (m.invoke(ops, op, Process.myUid(), context.packageName) as Int) == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            null
        }
    }

    fun batteryUnrestricted(context: Context): Boolean = try {
        (context.getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(context.packageName)
    } catch (_: Exception) {
        false
    }

    /**
     * Android has put LockFeed in "Restricted" battery mode: the user did, or the phone did automatically because
     * LockFeed itself is rarely opened. Then the lock can't restart in the background once stopped, and only
     * comes back when the app is opened.
     */
    fun backgroundRestricted(context: Context): Boolean {
        return try {
            val am = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            if (Build.VERSION.SDK_INT >= 28 && am.isBackgroundRestricted) return true
            if (Build.VERSION.SDK_INT >= 30) {
                val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as android.app.usage.UsageStatsManager
                return usm.appStandbyBucket >= android.app.usage.UsageStatsManager.STANDBY_BUCKET_RESTRICTED
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun start(context: Context, vararg intents: Intent): Boolean {
        for (i in intents) {
            try {
                context.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: Exception) {
            }
        }
        return false
    }

    private fun appDetails(context: Context) =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}"))

    /** "Other permissions" page where MIUI keeps the background pop-up switch. */
    fun openPopupPermission(context: Context) = start(
        context,
        Intent("miui.intent.action.APP_PERM_EDITOR")
            .setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.PermissionsEditorActivity")
            .putExtra("extra_pkgname", context.packageName),
        Intent("miui.intent.action.APP_PERM_EDITOR")
            .setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.AppPermissionsEditorActivity")
            .putExtra("extra_pkgname", context.packageName),
        appDetails(context),
    )

    fun openAutostart(context: Context) = start(
        context,
        Intent().setComponent(ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity")),
        Intent().setComponent(ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity")),
        Intent().setComponent(ComponentName("com.oplus.safecenter", "com.oplus.safecenter.permission.startup.StartupAppListActivity")),
        Intent().setComponent(ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity")),
        appDetails(context),
    )

    /**
     * Xiaomi's own battery saver list; elsewhere LockFeed's App info page, where Android 12+ has "App battery
     * usage: Unrestricted / Optimised / Restricted" (the general optimisation list can't undo "Restricted").
     */
    fun openBattery(context: Context) = start(
        context,
        *listOfNotNull(
            if (isXiaomi) Intent("miui.intent.action.POWER_HIDE_MODE_APP_LIST").addCategory(Intent.CATEGORY_DEFAULT) else null,
            appDetails(context),
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
        ).toTypedArray(),
    )

    fun info(context: Context): Map<String, Any?> = mapOf(
        "brand" to name,
        "xiaomi" to isXiaomi,
        "needsGuide" to (isXiaomi || isOppoFamily || isVivo),
        "popupAllowed" to backgroundPopupAllowed(context),
        "autostartAllowed" to autostartAllowed(context),
        "batteryOk" to batteryUnrestricted(context),
        "restricted" to backgroundRestricted(context),
        "lockWasOffAt" to LockStore.get(context).lockWasOffAt,
    )
}
