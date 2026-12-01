package com.nihal.lockfeed

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import java.lang.ref.WeakReference

/** Full-screen quiz gate shown on top of a locked app. */
class LockActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        LockEngine.ensure(applicationContext)
        current = WeakReference(this)
        super.onCreate(savedInstanceState)
        // Arrived late: the quiz is already running in the backup overlay, so don't show it twice.
        if (BlockOverlay.isShowing) {
            closedForOverlay = true
            finish()
        }
    }

    private var closedForOverlay = false

    override fun getCachedEngineId(): String = LockEngine.ENGINE_ID

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        current = WeakReference(this)
        target?.let { LockEngine.notifyTarget(it, labelFor(this, it)) }
    }

    override fun onResume() {
        super.onResume()
        current = WeakReference(this)
        // This phone can show the quiz screen (even if it was slow once): no need for the overlay.
        LockStore.get(this).apply {
            overlayGate = false
            gateMisses = 0
        }
    }

    override fun onDestroy() {
        if (current?.get() === this) current = null
        super.onDestroy()
        // This screen borrowed the quiz engine for a moment; give it back to the overlay.
        if (closedForOverlay) {
            BlockOverlay.reattachActive()
            // The closing screen's last lifecycle calls can land after this and pause the engine.
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ BlockOverlay.reattachActive() }, 300)
        }
    }

    companion object {
        @Volatile var target: String? = null
        private var current: WeakReference<LockActivity>? = null

        fun show(context: Context, pkg: String) {
            target = pkg
            LockEngine.ensure(context.applicationContext)
            LockEngine.notifyTarget(pkg, labelFor(context, pkg))
            val intent = Intent(context, LockActivity::class.java).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                    Intent.FLAG_ACTIVITY_NO_ANIMATION
            )
            context.startActivity(intent)
        }

        fun finishGate() {
            current?.get()?.let {
                it.finish()
                it.overridePendingTransitionCompat()
            }
            current = null
        }

        fun labelFor(context: Context, pkg: String): String = try {
            val pm = context.packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (_: Exception) {
            pkg
        }

        @Suppress("DEPRECATION")
        private fun FlutterActivity.overridePendingTransitionCompat() {
            overridePendingTransition(0, android.R.anim.fade_out)
        }
    }
}
