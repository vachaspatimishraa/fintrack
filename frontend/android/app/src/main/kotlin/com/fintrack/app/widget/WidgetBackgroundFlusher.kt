package com.fintrack.app.widget

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Coordinates widget transaction flushing: uses MainActivity's live FlutterEngine
 * channel when alive (avoiding duplicate isolates/races), and falls back to a
 * serialized headless FlutterEngine only when the main app is closed.
 */
object WidgetBackgroundFlusher {
    private const val CHANNEL_NAME = "com.fintrack.app/home_widgets"
    private var activeMainChannel: MethodChannel? = null
    private var activeHeadlessEngine: FlutterEngine? = null
    private var pendingRetrigger = false
    private val mainHandler = Handler(Looper.getMainLooper())
    private var cleanupRunnable: Runnable? = null

    fun attachMainChannel(channel: MethodChannel) {
        mainHandler.post {
            activeMainChannel = channel
        }
    }

    fun detachMainChannel() {
        mainHandler.post {
            activeMainChannel = null
        }
    }

    fun flush(context: Context) {
        val appContext = context.applicationContext
        mainHandler.post {
            val liveChannel = activeMainChannel
            if (liveChannel != null) {
                try {
                    liveChannel.invokeMethod("flushPendingWidgetTransactions", null)
                    return@post
                } catch (_: Exception) {
                    activeMainChannel = null
                }
            }

            if (activeHeadlessEngine != null) {
                pendingRetrigger = true
                return@post
            }
            startHeadlessEngine(appContext)
        }
    }

    private fun startHeadlessEngine(appContext: Context) {
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            if (!loader.initialized()) {
                loader.startInitialization(appContext)
            }
            loader.ensureInitializationComplete(appContext, null)

            val engine = FlutterEngine(appContext)
            activeHeadlessEngine = engine

            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL_NAME)
                .setMethodCallHandler { call, result ->
                    when (call.method) {
                        "notifyBackgroundSyncComplete" -> {
                            WalletWidgetProvider.refreshAllWidgets(appContext)
                            result.success(null)
                            teardownOrRetrigger(appContext)
                        }
                        "refreshWidgets" -> {
                            WalletWidgetProvider.refreshAllWidgets(appContext)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                }

            val safetyRunnable = Runnable {
                WalletWidgetProvider.refreshAllWidgets(appContext)
                teardownOrRetrigger(appContext)
            }
            cleanupRunnable = safetyRunnable
            mainHandler.postDelayed(safetyRunnable, 12_000L)

            val entrypoint = DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "widgetBackgroundEntrypoint",
            )
            engine.dartExecutor.executeDartEntrypoint(entrypoint)
        } catch (_: Exception) {
            cleanupEngine()
        }
    }

    private fun teardownOrRetrigger(appContext: Context) {
        cleanupEngine()
        if (pendingRetrigger) {
            pendingRetrigger = false
            flush(appContext)
        }
    }

    private fun cleanupEngine() {
        cleanupRunnable?.let { mainHandler.removeCallbacks(it) }
        cleanupRunnable = null
        activeHeadlessEngine?.destroy()
        activeHeadlessEngine = null
    }
}
