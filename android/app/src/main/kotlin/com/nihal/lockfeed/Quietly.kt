package com.nihal.lockfeed

import android.util.Log

/**
 * Best-effort calls where failure is expected and harmless: removing a window that's already gone, unregistering
 * twice, a toast during shutdown. The failure is logged at debug level instead of being swallowed silently.
 */
internal inline fun quietly(what: String, block: () -> Unit) {
    try {
        block()
    } catch (e: Exception) {
        Log.d("LockFeed", "$what: ${e.javaClass.simpleName}: ${e.message}")
    }
}

/** Like [quietly], for Flutter engine calls that can also throw errors (not only exceptions) while detaching. */
internal inline fun quietlyAny(what: String, block: () -> Unit) {
    try {
        block()
    } catch (e: Throwable) {
        Log.d("LockFeed", "$what: ${e.javaClass.simpleName}: ${e.message}")
    }
}
