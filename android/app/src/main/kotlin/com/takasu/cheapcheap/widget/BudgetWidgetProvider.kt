package com.takasu.cheapcheap.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import com.takasu.cheapcheap.R
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.YearMonth

class BudgetWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = WidgetSnapshot.parse(widgetData.getString(WidgetSnapshot.KEY, null))
        for (widgetId in appWidgetIds) {
            val config = BudgetWidgetConfiguration.parse(
                widgetData.getString(configKey(widgetId), null)
            )
            val views = buildViews(context, appWidgetManager, widgetId, snapshot, config)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        val editor = HomeWidgetPlugin.getData(context).edit()
        for (widgetId in appWidgetIds) {
            editor.remove(configKey(widgetId))
        }
        editor.apply()
    }

    private fun buildViews(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        snapshot: WidgetSnapshot?,
        config: BudgetWidgetConfiguration?,
    ): RemoteViews {
        val options = appWidgetManager.getAppWidgetOptions(widgetId)
        val minWidthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180)
        val isWide = minWidthDp >= 250
        val layout = if (isWide) R.layout.widget_budget_wide else R.layout.widget_budget
        val views = RemoteViews(context.packageName, layout)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            WidgetRenderers.clickIntent(
                context,
                "cheapcheap://widget/budget?widgetId=$widgetId",
            ),
        )

        if (snapshot == null) {
            val palette = WidgetRenderers.fallbackPalette(context)
            renderMessage(
                views = views,
                palette = palette,
                title = context.getString(R.string.widget_budget_label),
                body = "—",
                accessibility = context.getString(R.string.widget_budget_label),
            )
            return views
        }

        val palette = WidgetRenderers.paletteFor(snapshot, context)
        if (config == null) {
            renderMessage(
                views = views,
                palette = palette,
                title = snapshot.labels.notConfigured,
                body = snapshot.labels.placeholder,
                accessibility = snapshot.labels.notConfigured,
            )
            return views
        }

        val budget = snapshot.budgetById(config.budgetId)
        if (budget == null) {
            renderMessage(
                views = views,
                palette = palette,
                title = snapshot.labels.unavailable,
                body = snapshot.labels.placeholder,
                accessibility = snapshot.labels.unavailable,
            )
            return views
        }

        if (!budget.hasLimit) {
            renderMessage(
                views = views,
                palette = palette,
                title = budget.title,
                body = snapshot.labels.noLimit,
                accessibility = budget.noLimitAccessibilityText,
            )
            return views
        }

        val entry = budget.currentEntry(YearMonth.now())
        if (entry == null) {
            renderMessage(
                views = views,
                palette = palette,
                title = budget.title,
                body = snapshot.labels.refreshNeeded,
                accessibility = snapshot.labels.refreshNeeded,
            )
            return views
        }

        renderBudget(
            context = context,
            views = views,
            palette = palette,
            snapshot = snapshot,
            budget = budget,
            entry = entry,
            representation = config.representation,
            minWidthDp = minWidthDp,
            isWide = isWide,
        )
        return views
    }

    private fun renderMessage(
        views: RemoteViews,
        palette: WidgetPalette,
        title: String,
        body: String,
        accessibility: String,
    ) {
        WidgetRenderers.applyRootBackground(views, palette)
        views.setViewVisibility(R.id.budget_bar, View.GONE)
        views.setViewVisibility(R.id.budget_gauge, View.GONE)
        views.setViewVisibility(R.id.budget_warning_icon, View.GONE)
        views.setViewVisibility(R.id.budget_status, View.GONE)
        views.setViewVisibility(R.id.budget_percent, View.GONE)
        views.setTextViewText(R.id.budget_title, title)
        views.setTextViewText(R.id.budget_amounts, body)
        views.setTextColor(R.id.budget_title, palette.onSurface)
        views.setTextColor(R.id.budget_amounts, palette.onSurface)
        views.setContentDescription(R.id.widget_root, accessibility)
    }

    private fun renderBudget(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        snapshot: WidgetSnapshot,
        budget: WidgetBudgetSnapshot,
        entry: BudgetPeriodSummary,
        representation: String,
        minWidthDp: Int,
        isWide: Boolean,
    ) {
        val over = entry.isOverBudget
        val background = if (over) palette.warningContainer else palette.surface
        val foreground = if (over) palette.onWarningContainer else palette.onSurface
        val accent = if (over) palette.warning else palette.primary
        views.setInt(R.id.widget_root, "setBackgroundColor", background)
        views.setTextViewText(R.id.budget_title, budget.title)
        views.setTextColor(R.id.budget_title, foreground)
        val amounts = "${snapshot.labels.spent}: ${entry.spentText}\n" +
            "${snapshot.labels.limit}: ${budget.limitText}"
        views.setTextViewText(R.id.budget_amounts, amounts)
        views.setTextColor(R.id.budget_amounts, foreground)
        views.setTextViewText(R.id.budget_percent, entry.percentText)
        views.setTextColor(R.id.budget_percent, if (over) accent else foreground)
        views.setViewVisibility(R.id.budget_percent, View.VISIBLE)

        if (over) {
            views.setViewVisibility(R.id.budget_warning_icon, View.VISIBLE)
            views.setImageViewResource(R.id.budget_warning_icon, R.drawable.widget_warning)
            views.setInt(R.id.budget_warning_icon, "setColorFilter", accent)
            views.setViewVisibility(R.id.budget_status, View.VISIBLE)
            views.setTextViewText(R.id.budget_status, snapshot.labels.overBudget)
            views.setTextColor(R.id.budget_status, accent)
        } else {
            views.setViewVisibility(R.id.budget_warning_icon, View.GONE)
            views.setViewVisibility(R.id.budget_status, View.GONE)
        }

        val density = context.resources.displayMetrics.density
        val widthPx = (minWidthDp.coerceIn(120, 420) * density).toInt().coerceAtLeast(120)
        if (representation == "gauge") {
            views.setViewVisibility(R.id.budget_bar, View.GONE)
            views.setViewVisibility(R.id.budget_gauge, View.VISIBLE)
            val heightDp = if (isWide) 84 else 56
            val heightPx = (heightDp * density).toInt().coerceAtLeast(48)
            views.setImageViewBitmap(
                R.id.budget_gauge,
                BudgetGaugeRenderer.renderGauge(
                    progress = entry.progress,
                    overBudget = over,
                    palette = palette,
                    widthPx = widthPx,
                    heightPx = heightPx,
                ),
            )
        } else {
            views.setViewVisibility(R.id.budget_gauge, View.GONE)
            views.setViewVisibility(R.id.budget_bar, View.VISIBLE)
            val heightPx = (14 * density).toInt().coerceAtLeast(8)
            views.setImageViewBitmap(
                R.id.budget_bar,
                BudgetGaugeRenderer.renderBar(
                    progress = entry.progress,
                    overBudget = over,
                    palette = palette,
                    widthPx = widthPx,
                    heightPx = heightPx,
                ),
            )
        }
        views.setContentDescription(R.id.widget_root, entry.accessibilityText)
    }

    private fun configKey(widgetId: Int): String = "widget.budget.config.$widgetId"
}
