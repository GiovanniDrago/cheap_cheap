package com.takasu.cheapcheap.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

object BudgetGaugeRenderer {
    fun renderBar(
        progress: Double,
        overBudget: Boolean,
        palette: WidgetPalette,
        widthPx: Int,
        heightPx: Int,
    ): Bitmap {
        val width = widthPx.coerceAtLeast(1)
        val height = heightPx.coerceAtLeast(1)
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val radius = height / 2f

        val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = palette.outline
            alpha = 90
        }
        canvas.drawRoundRect(
            RectF(0f, 0f, width.toFloat(), height.toFloat()),
            radius,
            radius,
            trackPaint,
        )

        val fillWidth = (width * progress.coerceIn(0.0, 1.0)).toFloat()
        if (fillWidth > 0f) {
            val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (overBudget) palette.warning else palette.primary
            }
            val fillRect = RectF(0f, 0f, fillWidth.coerceAtLeast(height.toFloat()), height.toFloat())
            canvas.drawRoundRect(fillRect, radius, radius, fillPaint)
        }
        return bitmap
    }

    fun renderGauge(
        progress: Double,
        overBudget: Boolean,
        palette: WidgetPalette,
        widthPx: Int,
        heightPx: Int,
    ): Bitmap {
        val width = widthPx.coerceAtLeast(1)
        val height = heightPx.coerceAtLeast(1)
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val clamped = progress.coerceIn(0.0, 1.0).toFloat()
        val arcStrokeWidth = (height * 0.075f).coerceAtLeast(3f)
        val padding = max(2f, height * 0.04f)
        // Reserve half the stroke width plus padding so the arc, ticks, needle,
        // and hub stay inside the bitmap on every side.
        val sideInset = arcStrokeWidth / 2f + padding
        val radius = min(width / 2f - sideInset, height - sideInset * 2f)
            .coerceAtLeast(1f)
        val centerX = width / 2f
        val centerY = height - sideInset
        val arcRect = RectF(
            centerX - radius,
            centerY - radius,
            centerX + radius,
            centerY + radius,
        )

        val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeWidth = arcStrokeWidth
            color = palette.outline
            alpha = 110
        }
        canvas.drawArc(arcRect, 180f, 180f, false, trackPaint)

        val tickPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeWidth = (arcStrokeWidth * 0.55f).coerceAtLeast(1.5f)
            color = palette.onSurface
            alpha = 170
        }
        for (index in 0..10) {
            val angle = Math.toRadians(180.0 + 18.0 * index)
            val inner = radius * 0.86f
            val outer = radius
            canvas.drawLine(
                centerX + cos(angle).toFloat() * inner,
                centerY + sin(angle).toFloat() * inner,
                centerX + cos(angle).toFloat() * outer,
                centerY + sin(angle).toFloat() * outer,
                tickPaint,
            )
        }

        val accent = if (overBudget) palette.warning else palette.primary
        val valuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeWidth = arcStrokeWidth
            color = accent
        }
        canvas.drawArc(arcRect, 180f, 180f * clamped, false, valuePaint)

        val needleAngle = Math.toRadians(180.0 + 180.0 * clamped)
        val needlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeWidth = (arcStrokeWidth * 0.8f).coerceAtLeast(2f)
            color = accent
        }
        val needleEndX = centerX + cos(needleAngle).toFloat() * radius * 0.78f
        val needleEndY = centerY + sin(needleAngle).toFloat() * radius * 0.78f
        canvas.drawLine(centerX, centerY, needleEndX, needleEndY, needlePaint)

        val hubPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = accent
        }
        canvas.drawCircle(centerX, centerY, (radius * 0.08f).coerceAtLeast(2.5f), hubPaint)

        return bitmap
    }
}
