package com.benahmetcelik.weekwheel

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** Payload written by lib/services/widget_sync.dart through home_widget (HomeWidgetPreferences). */
internal object WidgetData {
    data class Item(val name: String, val date: LocalDate, val color: Int)
    data class Payload(
        val pro: Boolean, val items: List<Item>, val today: String, val tomorrow: String,
        val inDays: String, val empty: String, val locked: String, val title: String,
    )

    val palette = intArrayOf(
        0xFF047857.toInt(), 0xFF1D4ED8.toInt(), 0xFFB45309.toInt(), 0xFF4D7C0F.toInt(),
        0xFFC2410C.toInt(), 0xFF6D28D9.toInt(), 0xFFBE123C.toInt(), 0xFF57534E.toInt(),
    )

    fun load(context: Context): Payload {
        val raw = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE).getString("ww_widget", null)
        val today = LocalDate.now()
        return try {
            val j = JSONObject(raw ?: "{}")
            val arr = j.optJSONArray("items")
            val items = mutableListOf<Item>()
            if (arr != null) for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val d = LocalDate.parse(o.getString("date"))
                if (!d.isBefore(today)) items.add(Item(o.getString("name"), d, o.optInt("color", 0)))
            }
            Payload(
                j.optBoolean("pro", false), items, j.optString("today", "Today"), j.optString("tomorrow", "Tomorrow"),
                j.optString("in_days", "in {n} days"), j.optString("empty", "No chores yet"),
                j.optString("locked", "This widget needs Weekwheel Pro"), j.optString("title", "Next up"),
            )
        } catch (e: Exception) {
            Payload(false, emptyList(), "Today", "Tomorrow", "in {n} days", "No chores yet", "This widget needs Weekwheel Pro", "Next up")
        }
    }

    fun relative(p: Payload, d: LocalDate): String {
        val n = ChronoUnit.DAYS.between(LocalDate.now(), d)
        return when (n) { 0L -> p.today; 1L -> p.tomorrow; else -> p.inDays.replace("{n}", n.toString()) }
    }

    fun openApp(context: Context): PendingIntent {
        val i = Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return PendingIntent.getActivity(context, 0, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }
}

/** Small widget: next chore + days left. Free users get one instance; further ones need Pro. */
class NextChoreWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        val p = WidgetData.load(context)
        val all = manager.getAppWidgetIds(ComponentName(context, NextChoreWidget::class.java)).sorted()
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_small)
            v.setOnClickPendingIntent(R.id.ww_root, WidgetData.openApp(context))
            val allowed = p.pro || all.isEmpty() || id == all.first()
            val next = p.items.firstOrNull()
            v.setTextViewText(R.id.ww_title, p.title)
            when {
                !allowed -> { v.setTextViewText(R.id.ww_name, p.locked); v.setViewVisibility(R.id.ww_when, View.GONE); v.setInt(R.id.ww_dot, "setColorFilter", 0xFFA8A29E.toInt()) }
                next == null -> { v.setTextViewText(R.id.ww_name, p.empty); v.setViewVisibility(R.id.ww_when, View.GONE); v.setInt(R.id.ww_dot, "setColorFilter", WidgetData.palette[0]) }
                else -> {
                    v.setTextViewText(R.id.ww_name, next.name)
                    v.setViewVisibility(R.id.ww_when, View.VISIBLE)
                    v.setTextViewText(R.id.ww_when, WidgetData.relative(p, next.date))
                    v.setInt(R.id.ww_dot, "setColorFilter", WidgetData.palette[Math.floorMod(next.color, 8)])
                }
            }
            manager.updateAppWidget(id, v)
        }
    }
}

/** Medium widget: next three chores. Pro only. */
class NextThreeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        val p = WidgetData.load(context)
        val rows = listOf(
            Triple(R.id.ww_row1, R.id.ww_name1, R.id.ww_when1),
            Triple(R.id.ww_row2, R.id.ww_name2, R.id.ww_when2),
            Triple(R.id.ww_row3, R.id.ww_name3, R.id.ww_when3),
        )
        val dots = listOf(R.id.ww_dot1, R.id.ww_dot2, R.id.ww_dot3)
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_medium)
            v.setOnClickPendingIntent(R.id.ww_root, WidgetData.openApp(context))
            v.setTextViewText(R.id.ww_title, p.title)
            val message = when { !p.pro -> p.locked; p.items.isEmpty() -> p.empty; else -> null }
            v.setViewVisibility(R.id.ww_message, if (message == null) View.GONE else View.VISIBLE)
            v.setTextViewText(R.id.ww_message, message ?: "")
            rows.forEachIndexed { i, (row, name, whenId) ->
                val item = if (message == null) p.items.getOrNull(i) else null
                v.setViewVisibility(row, if (item == null) View.GONE else View.VISIBLE)
                if (item != null) {
                    v.setTextViewText(name, item.name)
                    v.setTextViewText(whenId, WidgetData.relative(p, item.date))
                    v.setInt(dots[i], "setColorFilter", WidgetData.palette[Math.floorMod(item.color, 8)])
                }
            }
            manager.updateAppWidget(id, v)
        }
    }
}
