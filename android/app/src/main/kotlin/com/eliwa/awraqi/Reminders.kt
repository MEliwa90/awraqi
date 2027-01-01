package com.eliwa.awraqi

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import org.json.JSONArray

/**
 * التنبيهات الحقيقية: AlarmManager بمواعيد مضبوطة (exact) + إعادة الجدولة بعد إعادة تشغيل الموبايل.
 */
object Reminders {
    const val CHANNEL_ID = "awraqi_reminders"
    const val PREFS = "awraqi_alarms"
    const val KEY = "reminders"
    private const val ACTION_REMIND = "com.eliwa.awraqi.REMIND"
    private const val TEST_ID = 990001

    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "تنبيهات المستندات",
                    NotificationManager.IMPORTANCE_HIGH
                )
                ch.description = "تنبيهات قبل انتهاء صلاحية مستنداتك"
                ch.enableVibration(true)
                nm.createNotificationChannel(ch)
            }
        }
    }

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun am(ctx: Context) = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun piFlags(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

    private fun remindIntent(ctx: Context, id: Int): Intent =
        Intent(ctx, ReminderReceiver::class.java).apply {
            action = ACTION_REMIND
            putExtra("id", id)
        }

    fun storedJson(ctx: Context): String = prefs(ctx).getString(KEY, "[]") ?: "[]"

    fun sync(ctx: Context, json: String): Int {
        cancelAll(ctx, storedJson(ctx))
        prefs(ctx).edit().putString(KEY, json).apply()
        return armAll(ctx, json)
    }

    fun cancelAll(ctx: Context, json: String) {
        try {
            val arr = JSONArray(json)
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            for (i in 0 until arr.length()) {
                val id = arr.getJSONObject(i).optInt("id", -1)
                if (id > 0) {
                    am(ctx).cancel(PendingIntent.getBroadcast(ctx, id, remindIntent(ctx, id), piFlags()))
                    nm.cancel(id)
                }
            }
        } catch (e: Exception) {
        }
    }

    fun armAll(ctx: Context, json: String): Int {
        var count = 0
        try {
            val arr = JSONArray(json)
            val now = System.currentTimeMillis()
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val id = o.optInt("id", -1)
                val time = o.optLong("time", 0L)
                if (id <= 0 || time <= now + 2000L) continue
                val ok = schedule(
                    ctx,
                    id,
                    time,
                    o.optString("title", "أوراقي"),
                    o.optString("body", ""),
                    o.optString("docId", "")
                )
                if (ok) count++
            }
        } catch (e: Exception) {
        }
        return count
    }

    private fun schedule(ctx: Context, id: Int, time: Long, title: String, body: String, docId: String): Boolean {
        val intent = remindIntent(ctx, id).apply {
            putExtra("title", title)
            putExtra("body", body)
            putExtra("docId", docId)
        }
        val pi = PendingIntent.getBroadcast(ctx, id, intent, piFlags())
        val manager = am(ctx)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, pi)
            } else {
                manager.setExact(AlarmManager.RTC_WAKEUP, time, pi)
            }
            true
        } catch (e: SecurityException) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, pi)
                } else {
                    manager.set(AlarmManager.RTC_WAKEUP, time, pi)
                }
                true
            } catch (e2: Exception) {
                false
            }
        } catch (e: Exception) {
            false
        }
    }

    fun scheduleTest(ctx: Context, seconds: Int) {
        ensureChannel(ctx)
        val time = System.currentTimeMillis() + seconds * 1000L
        schedule(
            ctx,
            TEST_ID,
            time,
            "أوراقي — تجربة تنبيه",
            "لو وصلتك الرسالة دي، التنبيهات شغالة تمام على موبايلك.",
            ""
        )
    }

    fun isIgnoringBattery(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(ctx.packageName)
    }

    fun requestIgnoreBattery(ctx: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        try {
            val i = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
            i.data = Uri.parse("package:" + ctx.packageName)
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(i)
        } catch (e: Exception) {
            try {
                val i2 = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                i2.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(i2)
            } catch (e2: Exception) {
            }
        }
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Reminders.ensureChannel(context)
        val id = intent.getIntExtra("id", 0)
        val title = intent.getStringExtra("title") ?: "أوراقي"
        val body = intent.getStringExtra("body") ?: ""
        val docId = intent.getStringExtra("docId") ?: ""

        val open = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (docId.isNotEmpty()) putExtra("docId", docId)
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = PendingIntent.getActivity(context, id, open, piFlags)

        val builder: Notification.Builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, Reminders.CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setSmallIcon(R.drawable.ic_stat_awraqi)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            builder.setPriority(Notification.PRIORITY_HIGH)
        }
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(id, builder.build())
        } catch (e: Exception) {
        }
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            Reminders.armAll(context, Reminders.storedJson(context))
        } catch (e: Exception) {
        }
    }
}
