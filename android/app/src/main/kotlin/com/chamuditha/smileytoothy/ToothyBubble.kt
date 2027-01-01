package com.chamuditha.smileytoothy

import android.animation.ValueAnimator
import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.view.animation.OvershootInterpolator
import android.widget.TextView
import kotlin.math.roundToInt

/** One small, temporary window. The scheduled notification remains independent. */
internal object ToothyBubble {
    private val handler = Handler(Looper.getMainLooper())
    private var remove: Runnable? = null
    var appVisible = false

    private fun prefs(context: Context) =
        context.getSharedPreferences("brush_alarms", Context.MODE_PRIVATE)

    fun status(context: Context): String = when {
        Build.VERSION.SDK_INT < 26 -> "unsupported"
        !Settings.canDrawOverlays(context) -> "permission"
        prefs(context).getBoolean("floatingToothy", false) -> "on"
        else -> "off"
    }

    fun setEnabled(context: Context, enabled: Boolean): String {
        if (!enabled) hide()
        if (!enabled || status(context) == "off") {
            prefs(context).edit().putBoolean("floatingToothy", enabled).apply()
        }
        return status(context)
    }

    fun hide() {
        remove?.run()
    }

    fun remind(context: Context, channel: String, text: String, night: Boolean,
               dismiss: String, open: Intent) {
        if (Build.VERSION.SDK_INT < 26 || appVisible || status(context) != "on") return
        val notifications = context.getSystemService(NotificationManager::class.java)
        val importance = notifications.getNotificationChannel(channel)?.importance ?: return
        if (importance < NotificationManager.IMPORTANCE_DEFAULT ||
            notifications.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL ||
            !context.getSystemService(PowerManager::class.java).isInteractive ||
            context.getSystemService(KeyguardManager::class.java).isKeyguardLocked) return

        val app = context.applicationContext
        val windowContext = if (Build.VERSION.SDK_INT >= 30) {
            val display = app.getSystemService(android.hardware.display.DisplayManager::class.java)
                .getDisplay(android.view.Display.DEFAULT_DISPLAY) ?: return
            app.createDisplayContext(display).createWindowContext(
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY, null)
        } else app
        show(windowContext, text, night, dismiss, open)
    }

    // Preview is attached to our own Activity and never needs special access.
    fun preview(activity: Activity, text: String, night: Boolean, dismiss: String) {
        show(activity, text, night, dismiss, null)
    }

    private fun show(context: Context, text: String, night: Boolean, dismiss: String, open: Intent?) {
        hide()
        val manager = context.getSystemService(WindowManager::class.java)
        val metrics = context.resources.displayMetrics
        fun dp(value: Int) = (value * metrics.density).roundToInt()
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT, WindowManager.LayoutParams.WRAP_CONTENT,
            if (open == null) WindowManager.LayoutParams.TYPE_APPLICATION_PANEL
            else WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            if (context is Activity) token = context.window.decorView.windowToken
            gravity = Gravity.TOP or Gravity.END
            y = (metrics.heightPixels * .26f).roundToInt()
            title = "Smiley Toothy"
        }
        val root = LayoutInflater.from(context).inflate(R.layout.toothy_bubble, null)
        val head = root.findViewById<View>(R.id.bubble_head)
        val message = root.findViewById<View>(R.id.bubble_message)
        val tail = root.findViewById<View>(R.id.bubble_tail)
        val label = root.findViewById<TextView>(R.id.bubble_text)
        val end = if (night) 0xff5337ae.toInt() else 0xff1051cc.toInt()
        val start = if (night) 0xff784ed0.toInt() else 0xff1772eb.toInt()
        message.background = GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT,
            intArrayOf(start, end)).apply { cornerRadius = dp(18).toFloat() }
        tail.setBackgroundColor(end)
        label.maxWidth = minOf(dp(216), (metrics.widthPixels - dp(144)).coerceAtLeast(dp(72)))
        label.text = text
        head.contentDescription = "Toothy · $text"
        root.findViewById<View>(R.id.bubble_face).background = GradientDrawable(
            GradientDrawable.Orientation.TOP_BOTTOM,
            intArrayOf(if (night) 0xffdac5ff.toInt() else 0xffb6edff.toInt(), start)
        ).apply {
            shape = GradientDrawable.OVAL
            setStroke(dp(2), Color.WHITE)
        }
        root.findViewById<View>(R.id.bubble_badge).background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(0xffff385c.toInt())
            setStroke(dp(1), Color.WHITE)
        }
        root.findViewById<View>(R.id.bubble_close).apply {
            contentDescription = dismiss
            setOnClickListener { hide() }
        }
        val tap = View.OnClickListener {
            if (open != null) {
                try {
                    context.startActivity(open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                } catch (error: RuntimeException) {
                    Log.w("ToothyBubble", "Could not open routine", error)
                }
            }
            hide()
        }
        head.setOnClickListener(tap)
        label.setOnClickListener(tap)
        manager.addView(root, params)
        val cleanup = Runnable {
            remove?.let { handler.removeCallbacks(it) }
            remove = null
            try {
                manager.removeViewImmediate(root)
            } catch (_: IllegalArgumentException) {
                // Android may already have removed the window on permission loss.
            }
        }
        remove = cleanup
        handler.postDelayed(cleanup, 7000)
        if (Build.VERSION.SDK_INT >= 26 && ValueAnimator.areAnimatorsEnabled()) {
            head.translationX = dp(68).toFloat()
            head.animate().translationX(0f).setInterpolator(OvershootInterpolator(1.3f))
                .setDuration(380).start()
            for (part in listOf(message, tail)) {
                part.alpha = 0f
                part.translationX = dp(14).toFloat()
                part.animate().alpha(1f).translationX(0f).setStartDelay(180).setDuration(220).start()
            }
        }
    }
}
