package com.chamuditha.smileytoothy

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log

/** Only launcher aliases change. MainActivity remains available to reminders. */
internal object ToothyLauncher {
    const val REFRESH = "com.chamuditha.smileytoothy.REFRESH_ICON"
    private val aliases = mapOf(
        "normal" to "ToothyNormal",
        "sad" to "ToothySad",
        "happy" to "ToothyHappy",
        "sleeping" to "ToothySleeping",
    )

    private fun preferences(context: Context) =
        context.getSharedPreferences("toothy_launcher", Context.MODE_PRIVATE)

    fun update(context: Context, mood: String, normalAt: Long = 0, sadAt: Long = 0): Boolean {
        if (mood !in aliases) return false
        preferences(context).edit().putString("mood", mood)
            .putLong("normalAt", normalAt).putLong("sadAt", sadAt).apply()
        return refresh(context)
    }

    // Read the latest plan even when a previous alarm was already in flight.
    // RTC lets the device sleep. A cosmetic change never needs an exact alarm.
    fun refresh(context: Context): Boolean {
        val prefs = preferences(context)
        val initial = prefs.getString("mood", null) ?: return false
        val normal = prefs.getLong("normalAt", 0)
        val sad = prefs.getLong("sadAt", 0)
        val now = System.currentTimeMillis()
        val mood = when {
            sad in 1L..now -> "sad"
            normal in 1L..now -> "normal"
            else -> initial
        }
        try {
            val alarm = context.getSystemService(AlarmManager::class.java)
            val intent = Intent(context, BrushAlarms::class.java).setAction(REFRESH)
            val pending = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
            val next = listOf(normal, sad).firstOrNull { it > now }
            if (next == null) alarm.cancel(pending)
            else alarm.set(AlarmManager.RTC, next, pending)
        } catch (error: RuntimeException) {
            Log.w("ToothyLauncher", "Could not schedule icon refresh", error)
        }
        return show(context, mood)
    }

    private fun show(context: Context, mood: String): Boolean {
        val target = aliases[mood] ?: return false
        val pm = context.packageManager
        val flags = PackageManager.DONT_KILL_APP
        try {
            // Enable the new entry first on devices without atomic updates.
            val changes = aliases.values.sortedBy { it != target }.mapNotNull { name ->
                val component = ComponentName(context, "${context.packageName}.$name")
                val current = pm.getComponentEnabledSetting(component)
                val active = when (current) {
                    PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> name == aliases["normal"]
                    else -> current == PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                }
                if (active == (name == target)) return@mapNotNull null
                val state = if (name == target) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                    else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                component to state
            }
            if (changes.isEmpty()) return true
            if (Build.VERSION.SDK_INT >= 33) {
                pm.setComponentEnabledSettings(changes.map { (component, state) ->
                    PackageManager.ComponentEnabledSetting(component, state, flags)
                })
            } else {
                for ((component, state) in changes) {
                    pm.setComponentEnabledSetting(component, state, flags)
                }
            }
            return true
        } catch (error: RuntimeException) {
            Log.w("ToothyLauncher", "Launcher icon update unavailable", error)
            return false
        }
    }
}
