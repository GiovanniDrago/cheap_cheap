package com.takasu.cheapcheap.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.takasu.cheapcheap.R
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.YearMonth

class BalanceWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = WidgetSnapshot.parse(widgetData.getString(WidgetSnapshot.KEY, null))
        for (widgetId in appWidgetIds) {
            val views = buildViews(context, snapshot)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun buildViews(context: Context, snapshot: WidgetSnapshot?): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_balance)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            WidgetRenderers.clickIntent(context, "cheapcheap://widget/balance"),
        )
        if (snapshot == null) {
            val palette = WidgetRenderers.fallbackPalette(context)
            WidgetRenderers.applyRootBackground(views, palette)
            val title = context.getString(R.string.widget_month_balance_label)
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, "—")
            views.setTextColor(R.id.balance_title, palette.onSurface)
            views.setTextColor(R.id.balance_amount, palette.onSurface)
            views.setContentDescription(R.id.widget_root, title)
            return views
        }

        val palette = WidgetRenderers.paletteFor(snapshot, context)
        WidgetRenderers.applyRootBackground(views, palette)
        views.setTextColor(R.id.balance_title, palette.onSurface)
        views.setTextColor(R.id.balance_amount, palette.onSurface)

        val entry = snapshot.balanceForMonth(YearMonth.now())
        if (entry == null) {
            val title = context.getString(R.string.widget_month_balance_label)
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, snapshot.labels.refreshNeeded)
            views.setContentDescription(R.id.widget_root, snapshot.labels.refreshNeeded)
            return views
        }

        views.setTextViewText(R.id.balance_title, entry.monthLabel)
        views.setTextViewText(R.id.balance_amount, entry.amountText)
        views.setContentDescription(R.id.widget_root, entry.accessibilityText)
        return views
    }
}
