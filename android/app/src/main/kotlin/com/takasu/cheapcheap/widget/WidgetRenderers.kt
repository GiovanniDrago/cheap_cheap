package com.takasu.cheapcheap.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.takasu.cheapcheap.MainActivity
import com.takasu.cheapcheap.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.roundToInt

object WidgetRenderers {
    data class WidgetSize(val widthDp: Int, val heightDp: Int)

    data class WidgetLayoutMetrics(val size: WidgetSize, val textScale: Float)

    fun widgetSize(
        context: Context,
        options: Bundle?,
        defaultWidthDp: Int,
        defaultHeightDp: Int,
    ): WidgetSize {
        val bundle = options ?: return WidgetSize(defaultWidthDp, defaultHeightDp)
        val minWidth = bundle
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, defaultWidthDp)
            .takeIf { it > 0 } ?: defaultWidthDp
        val minHeight = bundle
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, defaultHeightDp)
            .takeIf { it > 0 } ?: defaultHeightDp
        val maxWidth = bundle
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, minWidth)
            .coerceAtLeast(minWidth)
        val maxHeight = bundle
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, minHeight)
            .coerceAtLeast(minHeight)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            @Suppress("DEPRECATION")
            val sizes: ArrayList<SizeF>? = bundle.getParcelableArrayList<SizeF>(
                AppWidgetManager.OPTION_APPWIDGET_SIZES,
            )
            if (!sizes.isNullOrEmpty()) {
                val closest = sizes.minByOrNull { size ->
                    val width = size.width.roundToInt().coerceAtLeast(1)
                    val height = size.height.roundToInt().coerceAtLeast(1)
                    abs(width - minWidth) + abs(height - minHeight)
                }
                if (closest != null) {
                    return WidgetSize(
                        widthDp = closest.width.roundToInt().coerceIn(minWidth, maxWidth),
                        heightDp = closest.height.roundToInt().coerceIn(minHeight, maxHeight),
                    )
                }
            }
        }
        return WidgetSize(minWidth, minHeight)
    }

    fun layoutMetrics(
        context: Context,
        options: Bundle?,
        defaultWidthDp: Int,
        defaultHeightDp: Int,
        baseWidthDp: Float,
        baseHeightDp: Float,
    ): WidgetLayoutMetrics {
        val size = widgetSize(context, options, defaultWidthDp, defaultHeightDp)
        val widthScale = size.widthDp / baseWidthDp
        val heightScale = size.heightDp / baseHeightDp
        val textScale = min(widthScale, heightScale).coerceIn(0.8f, 1.5f)
        return WidgetLayoutMetrics(size = size, textScale = textScale)
    }

    fun setTextSizeSp(views: RemoteViews, viewId: Int, sizeSp: Float) {
        views.setTextViewTextSize(
            viewId,
            TypedValue.COMPLEX_UNIT_SP,
            sizeSp.coerceAtLeast(1f),
        )
    }

    fun applyBalanceEmphasis(
        views: RemoteViews,
        entry: BalancePeriodSummary,
        palette: WidgetPalette,
    ) {
        val color = when {
            entry.isPositive -> palette.positive
            entry.isNegative -> palette.error
            else -> palette.onSurface
        }
        views.setTextColor(R.id.balance_amount, color)
        if (entry.isPositive || entry.isNegative) {
            views.setViewVisibility(R.id.balance_trend_icon, View.VISIBLE)
            views.setImageViewResource(
                R.id.balance_trend_icon,
                if (entry.isPositive) R.drawable.widget_trend_up else R.drawable.widget_trend_down,
            )
            views.setInt(R.id.balance_trend_icon, "setColorFilter", color)
        } else {
            views.setViewVisibility(R.id.balance_trend_icon, View.GONE)
        }
    }

    fun hideBalanceEmphasis(views: RemoteViews) {
        views.setViewVisibility(R.id.balance_trend_icon, View.GONE)
    }

    fun paletteFor(snapshot: WidgetSnapshot, context: Context): WidgetPalette {
        return when (snapshot.themeMode.lowercase()) {
            "light" -> snapshot.light
            "dark" -> snapshot.dark
            else -> if (isNight(context)) snapshot.dark else snapshot.light
        }
    }

    fun fallbackPalette(context: Context): WidgetPalette {
        return if (isNight(context)) {
            WidgetPalette(
                surface = Color.rgb(28, 27, 31),
                onSurface = Color.rgb(230, 225, 229),
                primary = Color.rgb(208, 188, 255),
                onPrimary = Color.rgb(49, 33, 92),
                error = Color.rgb(242, 184, 181),
                onError = Color.rgb(96, 20, 24),
                outline = Color.rgb(147, 143, 153),
                warning = Color.rgb(242, 184, 181),
                warningContainer = Color.rgb(115, 25, 30),
                onWarningContainer = Color.rgb(255, 218, 214),
                positive = Color.rgb(129, 199, 132),
            )
        } else {
            WidgetPalette(
                surface = Color.WHITE,
                onSurface = Color.rgb(27, 27, 31),
                primary = Color.rgb(103, 80, 164),
                onPrimary = Color.WHITE,
                error = Color.rgb(179, 38, 30),
                onError = Color.WHITE,
                outline = Color.rgb(121, 116, 126),
                warning = Color.rgb(179, 38, 30),
                warningContainer = Color.rgb(255, 218, 214),
                onWarningContainer = Color.rgb(65, 0, 2),
                positive = Color.rgb(27, 94, 32),
            )
        }
    }

    fun isNight(context: Context): Boolean {
        val mode = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        return mode == Configuration.UI_MODE_NIGHT_YES
    }

    fun clickIntent(context: Context, uri: String): PendingIntent {
        return HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(uri),
        )
    }

    fun applyRootBackground(views: RemoteViews, palette: WidgetPalette) {
        views.setInt(R.id.widget_root, "setBackgroundColor", palette.surface)
    }
}
