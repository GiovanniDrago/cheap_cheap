package com.takasu.cheapcheap.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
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
            val options = appWidgetManager.getAppWidgetOptions(widgetId)
            val config = BudgetWidgetConfiguration.parse(
                widgetData.getString(configKey(widgetId), null)
            )
            val views = buildViews(context, options, widgetId, snapshot, config)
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
        options: Bundle?,
        widgetId: Int,
        snapshot: WidgetSnapshot?,
        config: BudgetWidgetConfiguration?,
    ): RemoteViews {
        val initialSize = WidgetRenderers.widgetSize(
            context = context,
            options = options,
            defaultWidthDp = 180,
            defaultHeightDp = 110,
        )
        val isWide = initialSize.widthDp >= 250
        val defaultWidthDp = if (isWide) 280 else 180
        val defaultHeightDp = if (isWide) 140 else 110
        val metrics = WidgetRenderers.layoutMetrics(
            context = context,
            options = options,
            defaultWidthDp = defaultWidthDp,
            defaultHeightDp = defaultHeightDp,
            baseWidthDp = defaultWidthDp.toFloat(),
            baseHeightDp = defaultHeightDp.toFloat(),
        )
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
                isWide = isWide,
                metrics = metrics,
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
                isWide = isWide,
                metrics = metrics,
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
                isWide = isWide,
                metrics = metrics,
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
                isWide = isWide,
                metrics = metrics,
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
                isWide = isWide,
                metrics = metrics,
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
            isWide = isWide,
            metrics = metrics,
        )
        return views
    }

    private fun renderMessage(
        views: RemoteViews,
        palette: WidgetPalette,
        title: String,
        body: String,
        accessibility: String,
        isWide: Boolean,
        metrics: WidgetRenderers.WidgetLayoutMetrics,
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
        WidgetRenderers.setTextSizeSp(
            views,
            R.id.budget_title,
            (if (isWide) 15f else 13f) * metrics.textScale,
        )
        WidgetRenderers.setTextSizeSp(
            views,
            R.id.budget_amounts,
            (if (isWide) 12f else 10f) * metrics.textScale,
        )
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
        isWide: Boolean,
        metrics: WidgetRenderers.WidgetLayoutMetrics,
    ) {
        val over = entry.isOverBudget
        val background = if (over) palette.warningContainer else palette.surface
        val foreground = if (over) palette.onWarningContainer else palette.onSurface
        val accent = if (over) palette.warning else palette.primary
        val titleSp = (if (isWide) 15f else 13f) * metrics.textScale
        val amountsSp = (if (isWide) 12f else 10f) * metrics.textScale
        val percentSp = (if (isWide) 17f else 14f) * metrics.textScale
        val statusSp = (if (isWide) 12f else 11f) * metrics.textScale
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
        WidgetRenderers.setTextSizeSp(views, R.id.budget_title, titleSp)
        WidgetRenderers.setTextSizeSp(views, R.id.budget_amounts, amountsSp)
        WidgetRenderers.setTextSizeSp(views, R.id.budget_percent, percentSp)

        if (over) {
            views.setViewVisibility(R.id.budget_warning_icon, View.VISIBLE)
            views.setImageViewResource(R.id.budget_warning_icon, R.drawable.widget_warning)
            views.setInt(R.id.budget_warning_icon, "setColorFilter", accent)
            views.setViewVisibility(R.id.budget_status, View.VISIBLE)
            views.setTextViewText(R.id.budget_status, snapshot.labels.overBudget)
            views.setTextColor(R.id.budget_status, accent)
            WidgetRenderers.setTextSizeSp(views, R.id.budget_status, statusSp)
        } else {
            views.setViewVisibility(R.id.budget_warning_icon, View.GONE)
            views.setViewVisibility(R.id.budget_status, View.GONE)
        }

        val density = context.resources.displayMetrics.density
        val horizontalPaddingDp = if (isWide) 12f else 8f
        val verticalPaddingDp = if (isWide) 12f else 8f
        val contentWidthDp = (metrics.size.widthDp - horizontalPaddingDp * 2f)
            .coerceAtLeast(48f)
        val contentHeightDp = (metrics.size.heightDp - verticalPaddingDp * 2f)
            .coerceAtLeast(48f)
        val widthPx = (contentWidthDp * density).toInt().coerceIn(48, 1024)
        if (representation == "gauge") {
            views.setViewVisibility(R.id.budget_bar, View.GONE)
            views.setViewVisibility(R.id.budget_gauge, View.VISIBLE)
            val estimatedTextHeightDp = (titleSp + amountsSp * 2f + percentSp) * 1.35f + 14f
            val availableGaugeHeightDp = (contentHeightDp - estimatedTextHeightDp)
                .coerceAtLeast(24f)
            val gaugeHeightDp = minOf(
                contentWidthDp / 2.05f,
                availableGaugeHeightDp,
            ).coerceIn(24f, 180f)
            val heightPx = (gaugeHeightDp * density).toInt().coerceIn(24, 512)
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
            val barHeightDp = ((if (isWide) 16f else 12f) * metrics.textScale)
                .coerceIn(8f, 24f)
            val heightPx = (barHeightDp * density).toInt().coerceAtLeast(8)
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
