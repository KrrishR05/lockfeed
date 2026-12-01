package com.nihal.lockfeed

import android.content.Context
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * A single, pre-warmed Flutter engine running the `lockMain` entrypoint. Keeping it
 * cached means the quiz gate opens without a cold Flutter start.
 */
object LockEngine {
    const val ENGINE_ID = "lockfeed_gate"

    private var channel: MethodChannel? = null

    fun ensure(context: Context): FlutterEngine {
        FlutterEngineCache.getInstance().get(ENGINE_ID)?.let { return it }
        val app = context.applicationContext
        val loader = FlutterInjector.instance().flutterLoader()
        if (!loader.initialized()) {
            loader.startInitialization(app)
            loader.ensureInitializationComplete(app, null)
        }
        val engine = FlutterEngine(app)
        val ch = MethodChannel(engine.dartExecutor.binaryMessenger, NativeBridge.CHANNEL)
        ch.setMethodCallHandler(NativeBridge(app, isGate = true))
        channel = ch
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "lockMain")
        )
        FlutterEngineCache.getInstance().put(ENGINE_ID, engine)
        return engine
    }

    /** Tell the Dart side which app is being guarded. */
    fun notifyTarget(pkg: String, label: String) {
        channel?.invokeMethod("lock", mapOf("package" to pkg, "label" to label))
    }
}
