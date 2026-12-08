package com.toru.ibadah

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import java.text.DateFormat
import java.util.Date

/**
 * Home-screen widget that shows the next prayer.
 *
 * The Flutter side writes the next few prayer times (as epoch milliseconds) into the
 * home_widget shared preferences under "upcoming". The widget picks the first one in the
 * future itself, so it stays correct after each prayer passes without the app running.
 * It also sets a one-shot alarm at the next prayer time to redraw itself.
 */
class PrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TICK ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerWidgetProvider::class.java))
            render(context, manager, ids)
        }
    }

    private fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val city = prefs.getString("city", "") ?: ""
        val now = System.currentTimeMillis()

        var nextName: String? = null
        var nextAt = 0L
        var afterName: String? = null
        var afterAt = 0L
        try {
            val arr = JSONArray(prefs.getString("upcoming", "[]"))
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val at = o.getLong("at")
                if (at <= now) continue
                if (nextName == null) {
                    nextName = o.getString("name"); nextAt = at
                } else {
                    afterName = o.getString("name"); afterAt = at
                    break
                }
            }
        } catch (_: Exception) {
        }

        val timeFmt = DateFormat.getTimeInstance(DateFormat.SHORT)
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val tap = PendingIntent.getActivity(
            context, 0, launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.prayer_widget)
            views.setOnClickPendingIntent(R.id.widget_root, tap)
            if (nextName == null) {
                views.setTextViewText(R.id.widget_label, "Ibadah")
                views.setTextViewText(R.id.widget_name, "Open app")
                views.setTextViewText(R.id.widget_time, "to refresh times")
                views.setViewVisibility(R.id.widget_countdown, View.GONE)
                views.setTextViewText(R.id.widget_after, city)
            } else {
                views.setTextViewText(R.id.widget_label, if (city.isEmpty()) "Next prayer" else city)
                views.setTextViewText(R.id.widget_name, nextName)
                views.setTextViewText(R.id.widget_time, timeFmt.format(Date(nextAt)))
                views.setViewVisibility(R.id.widget_countdown, View.VISIBLE)
                val base = SystemClock.elapsedRealtime() + (nextAt - now)
                views.setChronometer(R.id.widget_countdown, base, "in %s", true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    views.setChronometerCountDown(R.id.widget_countdown, true)
                }
                views.setTextViewText(
                    R.id.widget_after,
                    if (afterName != null) "Then $afterName ${timeFmt.format(Date(afterAt))}" else ""
                )
            }
            manager.updateAppWidget(id, views)
        }

        if (nextName != null) scheduleTick(context, nextAt + 1000)
    }

    private fun scheduleTick(context: Context, atMillis: Long) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PrayerWidgetProvider::class.java).setAction(ACTION_TICK)
        val pi = PendingIntent.getBroadcast(
            context, 7001, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        // A redraw a few minutes late is harmless, so an inexact alarm is enough here.
        am.set(AlarmManager.RTC, atMillis, pi)
    }

    companion object {
        const val PREFS = "HomeWidgetPreferences"
        const val ACTION_TICK = "com.toru.ibadah.WIDGET_TICK"
    }
}
