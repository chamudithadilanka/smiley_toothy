package com.chamuditha.smileytoothy

import android.content.Context
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import org.json.JSONObject

internal object ReminderCard {
    fun apply(
        builder: NotificationCompat.Builder,
        context: Context,
        item: JSONObject,
        body: String,
        night: Boolean,
        caption: JSONObject?,
    ) {
        val title = item.getString("title")
        val time = item.optString("time")
        builder.setSmallIcon(R.drawable.ic_tooth_status)
            .setColor(if (night) 0xff5c43bd.toInt() else 0xff1464da.toInt())
            .setContentTitle(title)
            .setContentText(body)

        // Older saved alarms lack the separate localized time. Keep the system
        // template for them and for large accessibility text.
        val full = caption?.optString("full").orEmpty()
        val compact = caption?.optString("compact").orEmpty()
        if (time.isBlank() || full.isBlank() || compact.isBlank() ||
            context.resources.configuration.fontScale > 1.25f) {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(body))
            return
        }
        fun card(expanded: Boolean): RemoteViews {
            val layout = if (expanded) R.layout.reminder_expanded else R.layout.reminder_compact
            return RemoteViews(context.packageName, layout).apply {
                setInt(R.id.reminder_card, "setBackgroundResource",
                    if (night) R.drawable.reminder_night else R.drawable.reminder_day)
                setTextViewText(R.id.reminder_title, title)
                setTextViewText(R.id.reminder_caption, if (expanded) full else compact)
                setTextViewText(R.id.reminder_time, time)
                if (expanded) {
                    setImageViewResource(R.id.reminder_sky,
                        if (night) R.drawable.reminder_sky_night else R.drawable.reminder_sky_day)
                }
            }
        }
        builder.setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(card(false))
            .setCustomBigContentView(card(true))
            .setCustomHeadsUpContentView(card(false))
    }
}
