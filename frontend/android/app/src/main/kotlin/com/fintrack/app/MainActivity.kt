package com.fintrack.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.WindowManager
import com.fintrack.app.widget.WalletWidgetProvider
import com.fintrack.app.widget.WidgetBackgroundFlusher
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.fintrack.app/security"
    private val WIDGET_CHANNEL = "com.fintrack.app/home_widgets"
    private val AUTH_CHANNEL = "com.fintrack.app/auth"
    private var authChannel: MethodChannel? = null
    private var pendingAuthCallbackUrl: String? = null
    private var pendingResult: MethodChannel.Result? = null
    private val REQUEST_CODE_CONFIRM_DEVICE_CREDENTIAL = 1001

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureAuthCallbackIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureAuthCallbackIntent(intent)
    }

    private fun captureAuthCallbackIntent(intent: Intent?) {
        val data = intent?.data ?: return
        if (data.scheme == "fintrack" && data.host == "auth") {
            val callbackUrl = data.toString()
            val channel = authChannel
            if (channel != null) {
                channel.invokeMethod("onAuthCallback", callbackUrl)
            } else {
                pendingAuthCallbackUrl = callbackUrl
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTH_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "launchExternalUrl" -> {
                    val rawUrl = call.argument<String>("url")
                    if (rawUrl.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        try {
                            val browserIntent = Intent(Intent.ACTION_VIEW, Uri.parse(rawUrl)).apply {
                                addCategory(Intent.CATEGORY_BROWSABLE)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(browserIntent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                }
                "consumePendingAuthCallback" -> {
                    result.success(pendingAuthCallbackUrl)
                    pendingAuthCallbackUrl = null
                }
                else -> result.notImplemented()
            }
        }
        authChannel = channel

        val widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
        widgetChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "refreshWidgets" -> {
                    WalletWidgetProvider.refreshAllWidgets(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        WidgetBackgroundFlusher.attachMainChannel(widgetChannel)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "setScreenshotProtection") {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
                result.success(null)
            } else if (call.method == "authenticateDeviceCredential") {
                val title = call.argument<String>("title") ?: "Authentication Required"
                val description = call.argument<String>("description") ?: "Confirm your device credentials"
                val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                if (keyguardManager.isDeviceSecure) {
                    val intent = keyguardManager.createConfirmDeviceCredentialIntent(title, description)
                    if (intent != null) {
                        pendingResult = result
                        startActivityForResult(intent, REQUEST_CODE_CONFIRM_DEVICE_CREDENTIAL)
                    } else {
                        result.success(false)
                    }
                } else {
                    result.success(false)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        authChannel?.setMethodCallHandler(null)
        authChannel = null
        WidgetBackgroundFlusher.detachMainChannel()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_CODE_CONFIRM_DEVICE_CREDENTIAL) {
            if (resultCode == Activity.RESULT_OK) {
                pendingResult?.success(true)
            } else {
                pendingResult?.success(false)
            }
            pendingResult = null
        }
    }
}
