package com.chamuditha.smileytoothy

import android.app.ActivityManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingTap: Map<String, String>? = null
    private var channel: MethodChannel? = null

    override fun onStart() {
        super.onStart()
        ToothyBubble.appVisible = true
        ToothyBubble.hide()
    }

    override fun onStop() {
        ToothyBubble.appVisible = false
        ToothyBubble.hide()
        super.onStop()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0) {
            captureTap(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        captureTap(intent)
    }

    // A restored Android task can receive onNewIntent before Dart has
    // attached its handler. Keep the tap until Dart explicitly consumes it.
    private fun captureTap(intent: Intent) {
        if (intent.action != BrushAlarms.OPEN) return
        val payload = intent.getStringExtra("payload") ?: return
        val id = intent.getIntExtra("notificationId", 0)
        if ((id !in 20000..99999 && id < 1200000000) || !payload.startsWith("brush:")) return
        NotificationManagerCompat.from(this).cancel(id)
        pendingTap = mapOf("payload" to payload, "action" to (intent.getStringExtra("actionId") ?: "view_app"))
        channel?.invokeMethod("tap", null)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smiley/privacy")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "clearLocalData" -> {
                        // Android clears storage, notifications and alarms, then stops the process.
                        result.success(getSystemService(ActivityManager::class.java).clearApplicationUserData())
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smiley/brush_alarms")
            .also { channel = it }
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "launcherIcon" -> result.success(ToothyLauncher.update(
                        this, call.argument<String>("mood") ?: "normal",
                        call.argument<Number>("normalAt")?.toLong() ?: 0L,
                        call.argument<Number>("sadAt")?.toLong() ?: 0L
                    ))
                    "bubbleStatus" -> result.success(ToothyBubble.status(this))
                    "setBubble" -> result.success(ToothyBubble.setEnabled(this, call.arguments == true))
                    "bubblePermission" -> {
                        val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"))
                        startActivity(intent)
                        result.success(null)
                    }
                    "previewBubble" -> {
                        ToothyBubble.preview(this, call.argument<String>("text")!!,
                            call.argument<Boolean>("night") == true, call.argument<String>("dismiss")!!)
                        result.success(null)
                    }
                    "takeTap" -> {
                        result.success(pendingTap)
                        pendingTap = null
                    }
                    "replace" -> {
                        BrushAlarms.replace(this, call.arguments as String?)
                        result.success(null)
                    }
                    "settings" -> {
                        val settings = when {
                            call.arguments == "exact" && Build.VERSION.SDK_INT >= 31 ->
                                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName"))
                            Build.VERSION.SDK_INT >= 26 -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                        }
                        startActivity(settings)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
