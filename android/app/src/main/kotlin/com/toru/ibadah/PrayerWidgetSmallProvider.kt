package com.toru.ibadah

import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews

/** One-row widget: next prayer, its time and a countdown. */
class PrayerWidgetSmallProvider : BasePrayerWidget() {
    override val layout = R.layout.prayer_widget_small
    override val tickRequestCode = 7002

    override fun fill(
        views: RemoteViews,
        prefs: SharedPreferences,
        next: Entry?,
        after: Entry?,
        now: Long,
    ) {
        if (next == null) {
            views.setTextViewText(R.id.widget_name, prefs.str("l_open", "Open app"))
            views.setTextViewText(R.id.widget_time, "")
            views.setViewVisibility(R.id.widget_countdown, View.GONE)
            return
        }
        views.setTextViewText(R.id.widget_name, next.name)
        views.setTextViewText(R.id.widget_time, next.time)
        startCountdown(views, prefs, next.at, now)
    }
}
