package com.eliwa.awraqi

import android.Manifest
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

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

        val shareCh = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.eliwa.awraqi/share")
        shareCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "shareFiles" -> result.success(shareFiles(call.argument<List<String>>("paths") ?: emptyList(), call.argument<String>("text") ?: ""))
                else -> result.notImplemented()
            }
        }
    }

    /// مشاركة صور ورقة واحدة بس برابط مؤقت للقراءة — من غير نسخ في المعرض.
    private fun shareFiles(paths: List<String>, text: String): Boolean {
        val uris = ArrayList<Uri>()
        for (p in paths) {
            val f = File(p)
            if (f.exists()) {
                try {
                    uris.add(FileProvider.getUriForFile(this, "$packageName.share", f))
                } catch (_: IllegalArgumentException) {
                }
            }
        }
        if (uris.isEmpty()) return false
        val intent = if (uris.size == 1) {
            Intent(Intent.ACTION_SEND).apply {
                type = "image/jpeg"
                putExtra(Intent.EXTRA_STREAM, uris[0])
            }
        } else {
            Intent(Intent.ACTION_SEND_MULTIPLE).apply {
                type = "image/jpeg"
                putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
            }
        }
        if (text.isNotEmpty()) intent.putExtra(Intent.EXTRA_TEXT, text)
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        val clip = ClipData.newRawUri("awraqi", uris[0])
        for (i in 1 until uris.size) clip.addItem(ClipData.Item(uris[i]))
        intent.clipData = clip
        startActivity(Intent.createChooser(intent, "شارك الورقة"))
        return true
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
