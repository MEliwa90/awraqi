package com.eliwa.awraqi

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var pendingDoc: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Reminders.ensureChannel(this)
        pendingDoc = intent?.getStringExtra("docId")

        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.eliwa.awraqi/alarms")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "sync" -> {
                    val json = call.argument<String>("json") ?: "[]"
                    result.success(Reminders.sync(this, json))
                }
                "test" -> {
                    val seconds = call.argument<Int>("seconds") ?: 60
                    Reminders.scheduleTest(this, seconds)
                    result.success(true)
                }
                "isIgnoringBattery" -> result.success(Reminders.isIgnoringBattery(this))
                "requestBattery" -> {
                    Reminders.requestIgnoreBattery(this)
                    result.success(true)
                }
                "requestNotifications" -> {
                    requestNotificationPermission()
                    result.success(true)
                }
                "pendingDoc" -> {
                    val d = pendingDoc
                    pendingDoc = null
                    result.success(d)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val docId = intent.getStringExtra("docId") ?: return
        val ch = channel
        if (ch != null) {
            ch.invokeMethod("opened", docId)
        } else {
            pendingDoc = docId
        }
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1001)
            }
        }
    }
}
