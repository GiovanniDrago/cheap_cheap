package com.takasu.cheapcheap.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.takasu.cheapcheap.R
import es.antonborri.home_widget.HomeWidgetProvider

class QuickAddWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = WidgetSnapshot.parse(widgetData.getString(WidgetSnapshot.KEY, null))
        val palette = if (snapshot != null) {
            WidgetRenderers.paletteFor(snapshot, context)
        } else {
            WidgetRenderers.fallbackPalette(context)
        }
        val addExpenseLabel = snapshot?.labels?.addExpenseA11y
            ?: context.getString(R.string.widget_add_expense_a11y)
        for (widgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(
                widgetId,
                buildViews(context, palette, addExpenseLabel),
            )
        }
    }

    private fun buildViews(
        context: Context,
        palette: WidgetPalette,
        addExpenseLabel: String,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_quick_add)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            WidgetRenderers.clickIntent(context, "cheapcheap://widget/add-expense"),
        )
        WidgetRenderers.applyRootBackground(views, palette)
        views.setImageViewResource(R.id.quick_add_icon, R.drawable.widget_add_expense)
        views.setInt(R.id.quick_add_icon, "setColorFilter", palette.primary)
        views.setContentDescription(R.id.widget_root, addExpenseLabel)
        return views
    }
}
