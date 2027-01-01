package com.chamuditha.smileytoothy

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime

/** Keep each lead independent so a delayed alarm cannot block the next one. */
class BrushAlarms : BroadcastReceiver() {
    companion object {
        const val OPEN = "com.chamuditha.smileytoothy.OPEN_BRUSH_REMINDER"
        private const val STORE = "brush_alarms"
        private const val PLAN = "plan"
        private val sessions = listOf("Morning", "Night")
        private val leads = listOf(0, 30, 60)
        private fun JSONObject.customSessions() =
            optJSONObject("customDays")?.keys()?.asSequence()?.toSet().orEmpty()
        private val epoch = LocalDate.of(2020, 1, 1)
        private fun preferences(context: Context) =
            context.getSharedPreferences(STORE, Context.MODE_PRIVATE)

        fun replace(context: Context, json: String?) {
            ToothyBubble.hide()
            val old = preferences(context).getString(PLAN, null)?.let { JSONObject(it) }
            val plan = json?.let { JSONObject(it) }
            preferences(context).edit().putString(PLAN, json).apply()
            val names = sessions + (old?.customSessions().orEmpty() + plan?.customSessions().orEmpty())
            for (session in names) {
                for (lead in leads) schedule(context, plan, session, lead)
            }
            // A reminder already on screen must not advertise an obsolete time.
            if (old != null) {
                val days = old.getJSONObject("days")
                for (key in days.keys()) {
                    val date = LocalDate.parse(key)
                    val day = days.getJSONObject(key)
                    for (session in day.keys()) {
                        val item = day.getJSONObject(session)
                        val next = plan?.let { slot(it, date, session) }
                        if (next?.optInt("minute") != item.getInt("minute")) {
                            NotificationManagerCompat.from(context).cancel(cardId(item, date, session))
                        }
                    }
                }
            }
        }

        private fun cardId(item: JSONObject, date: LocalDate, session: String) =
            item.optInt("id", 20000 + (date.toEpochDay() - epoch.toEpochDay()).toInt() * 2 + sessions.indexOf(session))

        private fun alarm(context: Context, session: String, lead: Int, trigger: Long, backup: Boolean) =
            PendingIntent.getBroadcast(
                // Keep codes 0..3 for legacy due-time alarms during upgrades.
                context, sessions.indexOf(session).coerceAtLeast(0) + lead * 4 + if (backup) 2 else 0,
                Intent(context, BrushAlarms::class.java).setAction(session)
                    .putExtra("lead", lead).putExtra("trigger", trigger),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )

        private fun slot(plan: JSONObject, date: LocalDate, session: String): JSONObject? {
            val day = plan.getJSONObject("days").optJSONObject(date.toString())
                ?: plan.getJSONObject("defaults")
            return day.optJSONObject(session)
        }

        private fun dueAt(item: JSONObject, day: LocalDate, zone: ZoneId): ZonedDateTime =
            day.atTime(LocalTime.ofSecondOfDay(item.getLong("minute") * 60)).atZone(zone)

        private fun schedule(context: Context, plan: JSONObject?, session: String, lead: Int) {
            val manager = context.getSystemService(AlarmManager::class.java)
            val now = ZonedDateTime.now()
            var trigger = 0L
            if (plan != null) {
                // A custom entry occurs once. Only morning/night use defaults.
                val customDay = plan.optJSONObject("customDays")?.optString(session)
                val days = when {
                    session in sessions -> (0L..plan.getJSONObject("days").length() + 2L)
                        .asSequence().map { now.toLocalDate().plusDays(it) }
                    !customDay.isNullOrEmpty() -> sequenceOf(LocalDate.parse(customDay))
                    else -> emptySequence()
                }
                for (day in days) {
                    val item = slot(plan, day, session) ?: continue
                    if (lead != 0 && !item.has("before$lead")) continue
                    val next = dueAt(item, day, now.zone).minusMinutes(lead.toLong())
                    if (next.isAfter(now)) {
                        trigger = next.toInstant().toEpochMilli()
                        break
                    }
                }
            }
            val exact = alarm(context, session, lead, trigger, false)
            val flexible = alarm(context, session, lead, trigger, true)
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

        private fun notify(context: Context, plan: JSONObject, session: String, lead: Int, trigger: Long) {
            val now = System.currentTimeMillis()
            if (trigger <= 0 || trigger > now) return
            // Never deliver a stale preview after the next alert has become due.
            if (lead > 0 && now - trigger >= 30 * 60_000L) return
            val due = java.time.Instant.ofEpochMilli(trigger).atZone(ZoneId.systemDefault())
                .plusMinutes(lead.toLong())
            val date = due.toLocalDate()
            if (lead == 0 && date != LocalDate.now()) return
            val item = slot(plan, date, session) ?: return
            if (dueAt(item, date, due.zone) != due) return
            val prefs = preferences(context)
            val deliveryKey = if (lead == 0) session else "$session:$lead"
            if (prefs.getLong(deliveryKey, 0) == trigger) return
            // Only a real, outstanding routine becoming due changes Toothy.
            // Advance alerts, custom reminders and stale alarms keep the icon.
            if (lead == 0 && session in sessions) {
                ToothyLauncher.update(context, "sad")
            }
            val manager = NotificationManagerCompat.from(context)
            if (!manager.areNotificationsEnabled()) return
            val id = cardId(item, date, session)

            fun open(action: String?) = Intent(context, MainActivity::class.java)
                    .setAction(OPEN)
                    .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    .putExtra("notificationId", id)
                    .putExtra("payload", "brush:$date:$session")
                    .putExtra("actionId", action)
            fun tap(action: String?, index: Int): PendingIntent {
                val code = if (session in sessions) id * 16 else id
                return PendingIntent.getActivity(context, code + index, open(action),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            }

            val body = item.optString(if (lead == 0) "body" else "before$lead")
            if (body.isEmpty()) return
            val night = session == "Night" ||
                (session !in sessions && (due.hour >= 18 || due.hour < 6))
            val caption = plan.optJSONObject("captions")?.optJSONObject(lead.toString())
            val message = NotificationCompat.Builder(context, plan.getString("channel"))
                .also { builder ->
                    ReminderCard.apply(builder, context, item, body, night, caption)
                }
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .setWhen(trigger)
                .setOnlyAlertOnce(false)
                .setAutoCancel(true)
                .setContentIntent(tap(null, 0))
                .addAction(0, plan.getString("reschedule"), tap("reschedule", 1))
                .addAction(0, plan.getString("view_app"), tap("view_app", 2))
                .build()
            try {
                manager.notify(id, message)
                prefs.edit().putLong(deliveryKey, trigger).apply()
            } catch (_: SecurityException) {
                Log.i(STORE, "Notification access disabled")
                return
            }
            try {
                val text = caption?.optString("bubble").orEmpty().ifBlank { body }
                ToothyBubble.remind(context, plan.getString("channel"), text, night,
                    plan.optString("dismiss", "Dismiss"), open(null))
            } catch (error: RuntimeException) {
                // Access can be revoked between the permission check and addView.
                Log.w(STORE, "Floating reminder unavailable", error)
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ToothyLauncher.REFRESH) {
            ToothyLauncher.refresh(context)
            return
        }
        if (intent.action?.startsWith("android.") == true ||
            intent.action == "com.htc.intent.action.QUICKBOOT_POWERON") {
            ToothyLauncher.refresh(context)
        }
        val plan = preferences(context).getString(PLAN, null)?.let { JSONObject(it) } ?: return
        val session = intent.action
        if (session != null && (session in sessions || session in plan.customSessions())) {
            val lead = intent.getIntExtra("lead", 0)
            if (lead !in leads) return
            try {
                notify(context, plan, session, lead, intent.getLongExtra("trigger", 0))
            } finally {
                schedule(context, plan, session, lead)
            }
        } else {
            for (name in sessions + plan.customSessions()) {
                for (lead in leads) schedule(context, plan, name, lead)
            }
        }
    }
}
