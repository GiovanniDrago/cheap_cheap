package com.takasu.cheapcheap.widget

import android.app.PendingIntent
import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews
import com.takasu.cheapcheap.MainActivity
import com.takasu.cheapcheap.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent

object WidgetRenderers {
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
