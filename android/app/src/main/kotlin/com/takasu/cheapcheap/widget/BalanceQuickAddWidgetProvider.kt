package com.takasu.cheapcheap.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews
import com.takasu.cheapcheap.R
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.YearMonth

class BalanceQuickAddWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = WidgetSnapshot.parse(widgetData.getString(WidgetSnapshot.KEY, null))
        for (widgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(widgetId)
            val views = buildViews(context, options, snapshot)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        onUpdate(
            context,
            appWidgetManager,
            intArrayOf(appWidgetId),
            HomeWidgetPlugin.getData(context),
        )
    }

    private fun buildViews(
        context: Context,
        options: Bundle?,
        snapshot: WidgetSnapshot?,
    ): RemoteViews {
        val metrics = WidgetRenderers.layoutMetrics(
            context = context,
            options = options,
            defaultWidthDp = 140,
            defaultHeightDp = 60,
            baseWidthDp = 140f,
            baseHeightDp = 60f,
        )
        val views = RemoteViews(context.packageName, R.layout.widget_balance_quick_add)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            WidgetRenderers.clickIntent(context, "cheapcheap://widget/balance"),
        )
        views.setOnClickPendingIntent(
            R.id.balance_add_expense,
            WidgetRenderers.clickIntent(context, "cheapcheap://widget/add-expense"),
        )
        WidgetRenderers.setTextSizeSp(
            views,
            R.id.balance_title,
            12f * metrics.textScale,
        )
        WidgetRenderers.setTextSizeSp(
            views,
            R.id.balance_amount,
            18f * metrics.textScale,
        )
        WidgetRenderers.setTextSizeSp(
            views,
            R.id.balance_add_expense,
            24f * metrics.textScale,
        )
        val addExpenseLabel = snapshot?.labels?.addExpenseA11y
            ?: context.getString(R.string.widget_add_expense_a11y)
        views.setContentDescription(R.id.balance_add_expense, addExpenseLabel)

        if (snapshot == null) {
            val palette = WidgetRenderers.fallbackPalette(context)
            WidgetRenderers.applyRootBackground(views, palette)
            val title = context.getString(R.string.widget_month_balance_quick_add_label)
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, "—")
            views.setTextColor(R.id.balance_title, palette.onSurface)
            views.setTextColor(R.id.balance_amount, palette.onSurface)
            views.setTextColor(R.id.balance_add_expense, palette.primary)
            WidgetRenderers.hideBalanceEmphasis(views)
            views.setContentDescription(R.id.widget_root, title)
            return views
        }

        val palette = WidgetRenderers.paletteFor(snapshot, context)
        WidgetRenderers.applyRootBackground(views, palette)
        views.setTextColor(R.id.balance_title, palette.onSurface)
        views.setTextColor(R.id.balance_amount, palette.onSurface)
        views.setTextColor(R.id.balance_add_expense, palette.primary)

        val entry = snapshot.balanceForMonth(YearMonth.now())
        if (entry == null) {
            val title = context.getString(R.string.widget_month_balance_quick_add_label)
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, snapshot.labels.refreshNeeded)
            WidgetRenderers.hideBalanceEmphasis(views)
            views.setContentDescription(R.id.widget_root, snapshot.labels.refreshNeeded)
            return views
        }

        views.setTextViewText(R.id.balance_title, entry.monthLabel)
        views.setTextViewText(R.id.balance_amount, entry.amountText)
        WidgetRenderers.applyBalanceEmphasis(views, entry, palette)
        views.setContentDescription(R.id.widget_root, entry.accessibilityText)
        return views
    }
}
