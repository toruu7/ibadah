package com.toru.ibadah

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray

/**
 * Shared logic for the home-screen widgets that show the next prayer.
 *
 * The Flutter side writes upcoming prayers (name, epoch milliseconds and a formatted
 * time, already in the app's language) into the home_widget shared preferences under
 * "upcoming". The widget picks the first one in the future itself, so it stays correct
 * after each prayer passes without the app running. It sets a one-shot, non-waking
 * alarm at the next prayer time to redraw.
 */
abstract class BasePrayerWidget : AppWidgetProvider() {

    /** Layout and request code differ per widget size. */
    abstract val layout: Int
    abstract val tickRequestCode: Int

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
            val ids = manager.getAppWidgetIds(ComponentName(context, javaClass))
            render(context, manager, ids)
        }
    }

    protected class Entry(val name: String, val at: Long, val time: String)

    private fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()

        var next: Entry? = null
        var after: Entry? = null
        try {
            val arr = JSONArray(prefs.getString("upcoming", "[]"))
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val at = o.getLong("at")
                if (at <= now) continue
                val e = Entry(o.getString("name"), at, o.optString("time", ""))
                if (next == null) next = e else {
                    after = e
                    break
                }
            }
        } catch (_: Exception) {
        }

        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val tap = PendingIntent.getActivity(
            context, 0, launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (id in ids) {
            val views = RemoteViews(context.packageName, layout)
            views.setOnClickPendingIntent(R.id.widget_root, tap)
            fill(views, prefs, next, after, now)
            manager.updateAppWidget(id, views)
        }

        next?.let { scheduleTick(context, it.at + 1000) }
    }

    /** Writes the texts into [views]. [next] is null when there is no data yet. */
    protected abstract fun fill(
        views: RemoteViews,
        prefs: SharedPreferences,
        next: Entry?,
        after: Entry?,
        now: Long,
    )

    protected fun startCountdown(views: RemoteViews, prefs: SharedPreferences, at: Long, now: Long) {
        views.setViewVisibility(R.id.widget_countdown, View.VISIBLE)
        val base = SystemClock.elapsedRealtime() + (at - now)
        views.setChronometer(R.id.widget_countdown, base, prefs.str("l_in", "in %s"), true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            views.setChronometerCountDown(R.id.widget_countdown, true)
        }
    }

    protected fun SharedPreferences.str(key: String, fallback: String): String =
        getString(key, null)?.takeIf { it.isNotEmpty() } ?: fallback

    private fun scheduleTick(context: Context, atMillis: Long) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, javaClass).setAction(ACTION_TICK)
        val pi = PendingIntent.getBroadcast(
            context, tickRequestCode, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        // A redraw a few minutes late is harmless, so an inexact, non-waking alarm is
        // enough: it fires when the phone next wakes up anyway.
        am.set(AlarmManager.RTC, atMillis, pi)
    }

    companion object {
        const val PREFS = "HomeWidgetPreferences"
        const val ACTION_TICK = "com.toru.ibadah.WIDGET_TICK"
    }
}

/** 2x2 widget: city, next prayer, time, countdown, and the prayer after. */
class PrayerWidgetProvider : BasePrayerWidget() {
    override val layout = R.layout.prayer_widget
    override val tickRequestCode = 7001

    override fun fill(
        views: RemoteViews,
        prefs: SharedPreferences,
        next: Entry?,
        after: Entry?,
        now: Long,
    ) {
        val city = prefs.str("city", "")
        if (next == null) {
            views.setTextViewText(R.id.widget_label, "Ibadah")
            views.setTextViewText(R.id.widget_name, prefs.str("l_open", "Open app"))
            views.setTextViewText(R.id.widget_time, prefs.str("l_refresh", "to refresh times"))
            views.setViewVisibility(R.id.widget_countdown, View.GONE)
            views.setTextViewText(R.id.widget_after, city)
            return
        }
        views.setTextViewText(R.id.widget_label, city.ifEmpty { prefs.str("l_next", "Next prayer") })
        views.setTextViewText(R.id.widget_name, next.name)
        views.setTextViewText(R.id.widget_time, next.time)
        startCountdown(views, prefs, next.at, now)
        views.setTextViewText(
            R.id.widget_after,
            if (after != null) "${prefs.str("l_then", "Then")} ${after.name} ${after.time}" else ""
        )
    }
}
