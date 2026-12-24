package com.example.smiley_toothy

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime

/** Only the next morning and night alarms are needed. The OS can deliver
 * them and advance the calendar even when no Flutter engine is running. */
class BrushAlarms : BroadcastReceiver() {
    companion object {
        const val OPEN = "com.example.smiley_toothy.OPEN_BRUSH_REMINDER"
        private const val STORE = "brush_alarms"
        private const val PLAN = "plan"
        private val sessions = listOf("Morning", "Night")
        private val epoch = LocalDate.of(2020, 1, 1)
        private fun preferences(context: Context) =
            context.getSharedPreferences(STORE, Context.MODE_PRIVATE)

        fun replace(context: Context, json: String?) {
            val plan = json?.let { JSONObject(it) }
            preferences(context).edit().putString(PLAN, json).apply()
            for (session in sessions) schedule(context, plan, session)
        }

        private fun alarm(context: Context, session: String, trigger: Long, backup: Boolean) =
            PendingIntent.getBroadcast(
                context, sessions.indexOf(session) + if (backup) 2 else 0,
                Intent(context, BrushAlarms::class.java).setAction(session).putExtra("trigger", trigger),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )

        private fun slot(plan: JSONObject, date: LocalDate, session: String): JSONObject? {
            val day = plan.getJSONObject("days").optJSONObject(date.toString())
                ?: plan.getJSONObject("defaults")
            return day.optJSONObject(session)
        }

        private fun schedule(context: Context, plan: JSONObject?, session: String) {
            val manager = context.getSystemService(AlarmManager::class.java)
            val now = ZonedDateTime.now()
            var trigger = 0L
            if (plan != null) {
                // Every skipped date must have an explicit override.
                for (offset in 0L..(plan.getJSONObject("days").length() + 1).toLong()) {
                    val day = now.toLocalDate().plusDays(offset)
                    val item = slot(plan, day, session) ?: continue
                    val time = LocalTime.ofSecondOfDay(item.getLong("minute") * 60)
                    val next = day.atTime(time).atZone(now.zone)
                    if (next.isAfter(now)) {
                        trigger = next.toInstant().toEpochMilli()
                        break
                    }
                }
            }
            val exact = alarm(context, session, trigger, false)
            val flexible = alarm(context, session, trigger, true)
            if (trigger == 0L) {
                manager.cancel(exact)
                manager.cancel(flexible)
                return
            }
            // Android removes exact alarms when access is revoked. Keep a
            // flexible fallback, replaced by tomorrow's on delivery.
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, trigger, flexible)
            if (Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms()) {
                try {
                    manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, trigger, exact)
                } catch (_: SecurityException) {
                    Log.i(STORE, "Exact alarm access changed, using flexible alarm")
                }
            }
        }

        private fun notify(context: Context, plan: JSONObject, session: String, trigger: Long) {
            if (trigger <= 0 || trigger > System.currentTimeMillis()) return
            val due = java.time.Instant.ofEpochMilli(trigger).atZone(ZoneId.systemDefault())
            val date = due.toLocalDate()
            if (date != LocalDate.now()) return
            val item = slot(plan, date, session) ?: return
            if (date.atTime(LocalTime.ofSecondOfDay(item.getLong("minute") * 60))
                    .atZone(due.zone) != due) return
            val prefs = preferences(context)
            if (prefs.getLong(session, 0) == trigger) return
            val manager = NotificationManagerCompat.from(context)
            if (!manager.areNotificationsEnabled()) return
            val id = 20000 + (date.toEpochDay() - epoch.toEpochDay()).toInt() * 2 + sessions.indexOf(session)

            fun tap(action: String?, index: Int): PendingIntent {
                val intent = Intent(context, MainActivity::class.java)
                    .setAction(OPEN)
                    .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    .putExtra("notificationId", id)
                    .putExtra("payload", "brush:$date:$session")
                    .putExtra("actionId", action)
                return PendingIntent.getActivity(context, id * 16 + index, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            }

            val body = item.getString("body")
            val message = NotificationCompat.Builder(context, plan.getString("channel"))
                .setSmallIcon(R.drawable.ic_notification)
                .setLargeIcon(BitmapFactory.decodeResource(context.resources, R.drawable.ic_notification))
                .setColor(0xff155ae2.toInt())
                .setContentTitle(item.getString("title"))
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .setWhen(trigger)
                .setAutoCancel(true)
                .setContentIntent(tap(null, 0))
                .addAction(0, plan.getString("reschedule"), tap("reschedule", 1))
                .addAction(0, plan.getString("view_app"), tap("view_app", 2))
                .build()
            try {
                manager.notify(id, message)
                prefs.edit().putLong(session, trigger).apply()
            } catch (_: SecurityException) {
                Log.i(STORE, "Notification access disabled")
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val plan = preferences(context).getString(PLAN, null)?.let { JSONObject(it) } ?: return
        val session = intent.action
        if (session != null && session in sessions) {
            try {
                notify(context, plan, session, intent.getLongExtra("trigger", 0))
            } finally {
                schedule(context, plan, session)
            }
        } else {
            for (name in sessions) schedule(context, plan, name)
        }
    }
}
