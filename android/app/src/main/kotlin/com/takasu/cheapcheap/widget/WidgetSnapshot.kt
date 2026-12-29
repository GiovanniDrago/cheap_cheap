package com.takasu.cheapcheap.widget

import org.json.JSONArray
import org.json.JSONObject
import java.time.YearMonth
import java.util.Locale

data class WidgetPalette(
    val surface: Int,
    val onSurface: Int,
    val primary: Int,
    val onPrimary: Int,
    val error: Int,
    val onError: Int,
    val outline: Int,
    val warning: Int,
    val warningContainer: Int,
    val onWarningContainer: Int,
    val positive: Int,
)

data class BalancePeriodSummary(
    val key: String,
    val monthLabel: String,
    val amountText: String,
    val isNegative: Boolean,
    val isPositive: Boolean,
    val accessibilityText: String,
)

data class BudgetPeriodSummary(
    val key: String,
    val spentText: String,
    val percentText: String,
    val progress: Double,
    val isOverBudget: Boolean,
    val accessibilityText: String,
)

data class WidgetBudgetSnapshot(
    val id: String,
    val title: String,
    val period: String,
    val hasLimit: Boolean,
    val limitText: String,
    val noLimitAccessibilityText: String,
    val entries: Map<String, BudgetPeriodSummary>,
) {
    fun currentEntry(month: YearMonth): BudgetPeriodSummary? {
        return if (period == "annual") {
            entries[WidgetSnapshot.yearKey(month.year)]
        } else {
            entries[WidgetSnapshot.monthKey(month)]
        }
    }
}

data class WidgetSnapshotLabels(
    val refreshNeeded: String,
    val notConfigured: String,
    val unavailable: String,
    val noLimit: String,
    val overBudget: String,
    val spent: String,
    val limit: String,
    val placeholder: String,
    val addExpenseA11y: String,
)

data class WidgetSnapshot(
    val schemaVersion: Int,
    val locale: String,
    val currency: String,
    val themeMode: String,
    val light: WidgetPalette,
    val dark: WidgetPalette,
    val labels: WidgetSnapshotLabels,
    val balanceMonths: Map<String, BalancePeriodSummary>,
    val budgets: Map<String, WidgetBudgetSnapshot>,
) {
    fun balanceForMonth(month: YearMonth): BalancePeriodSummary? {
        return balanceMonths[monthKey(month)]
    }

    fun budgetById(id: String): WidgetBudgetSnapshot? = budgets[id]

    companion object {
        const val KEY = "widget.snapshot.v1"
        private const val CURRENT_SCHEMA_VERSION = 1
        private const val DEFAULT_POSITIVE_COLOR = 0xFF2E7D32.toInt()

        fun monthKey(month: YearMonth): String {
            return String.format(Locale.US, "%04d-%02d", month.year, month.monthValue)
        }

        fun yearKey(year: Int): String {
            return String.format(Locale.US, "%04d", year)
        }

        fun parse(raw: String?): WidgetSnapshot? {
            if (raw.isNullOrBlank()) return null
            return try {
                val root = JSONObject(raw)
                if (root.optInt("schemaVersion", -1) != CURRENT_SCHEMA_VERSION) {
                    return null
                }
                val colors = root.getJSONObject("colors")
                val labels = parseLabels(root.getJSONObject("labels"))
                val balanceMonths = parseBalanceMonths(
                    root.getJSONObject("balance").getJSONArray("months")
                )
                val budgets = parseBudgets(root.getJSONArray("budgets"))
                WidgetSnapshot(
                    schemaVersion = CURRENT_SCHEMA_VERSION,
                    locale = root.optString("locale", "en"),
                    currency = root.optString("currency", "EUR"),
                    themeMode = root.optString("themeMode", "system"),
                    light = parsePalette(colors.getJSONObject("light")),
                    dark = parsePalette(colors.getJSONObject("dark")),
                    labels = labels,
                    balanceMonths = balanceMonths,
                    budgets = budgets,
                )
            } catch (error: Exception) {
                null
            }
        }

        private fun parsePalette(json: JSONObject): WidgetPalette {
            return WidgetPalette(
                surface = json.getLong("surface").toInt(),
                onSurface = json.getLong("onSurface").toInt(),
                primary = json.getLong("primary").toInt(),
                onPrimary = json.getLong("onPrimary").toInt(),
                error = json.getLong("error").toInt(),
                onError = json.getLong("onError").toInt(),
                outline = json.getLong("outline").toInt(),
                warning = json.getLong("warning").toInt(),
                warningContainer = json.getLong("warningContainer").toInt(),
                onWarningContainer = json.getLong("onWarningContainer").toInt(),
                positive = json.optLong("positive", DEFAULT_POSITIVE_COLOR.toLong()).toInt(),
            )
        }

        private fun parseLabels(json: JSONObject): WidgetSnapshotLabels {
            return WidgetSnapshotLabels(
                refreshNeeded = json.getString("refreshNeeded"),
                notConfigured = json.getString("notConfigured"),
                unavailable = json.getString("unavailable"),
                noLimit = json.getString("noLimit"),
                overBudget = json.getString("overBudget"),
                spent = json.getString("spent"),
                limit = json.getString("limit"),
                placeholder = json.getString("placeholder"),
                addExpenseA11y = json.optString("addExpenseA11y", "Add expense"),
            )
        }

        private fun parseBalanceMonths(json: JSONArray): Map<String, BalancePeriodSummary> {
            val result = LinkedHashMap<String, BalancePeriodSummary>()
            for (index in 0 until json.length()) {
                val entry = json.getJSONObject(index)
                val summary = BalancePeriodSummary(
                    key = entry.getString("key"),
                    monthLabel = entry.getString("monthLabel"),
                    amountText = entry.getString("amountText"),
                    isNegative = entry.optBoolean("isNegative", false),
                    isPositive = entry.optBoolean("isPositive", false),
                    accessibilityText = entry.getString("accessibilityText"),
                )
                result[summary.key] = summary
            }
            return result
        }

        private fun parseBudgets(json: JSONArray): Map<String, WidgetBudgetSnapshot> {
            val result = LinkedHashMap<String, WidgetBudgetSnapshot>()
            for (index in 0 until json.length()) {
                val entry = json.getJSONObject(index)
                val entries = LinkedHashMap<String, BudgetPeriodSummary>()
                val entriesJson = entry.getJSONArray("entries")
                for (entryIndex in 0 until entriesJson.length()) {
                    val summaryJson = entriesJson.getJSONObject(entryIndex)
                    val summary = BudgetPeriodSummary(
                        key = summaryJson.getString("key"),
                        spentText = summaryJson.getString("spentText"),
                        percentText = summaryJson.getString("percentText"),
                        progress = summaryJson.getDouble("progress").coerceIn(0.0, 1.0),
                        isOverBudget = summaryJson.getBoolean("isOverBudget"),
                        accessibilityText = summaryJson.getString("accessibilityText"),
                    )
                    entries[summary.key] = summary
                }
                val budget = WidgetBudgetSnapshot(
                    id = entry.getString("id"),
                    title = entry.getString("title"),
                    period = entry.getString("period"),
                    hasLimit = entry.getBoolean("hasLimit"),
                    limitText = entry.getString("limitText"),
                    noLimitAccessibilityText = entry.getString("noLimitAccessibilityText"),
                    entries = entries,
                )
                result[budget.id] = budget
            }
            return result
        }
    }
}

data class BudgetWidgetConfiguration(
    val budgetId: String,
    val representation: String,
) {
    companion object {
        fun parse(raw: String?): BudgetWidgetConfiguration? {
            if (raw.isNullOrBlank()) return null
            return try {
                val json = JSONObject(raw)
                val budgetId = json.optString("budgetId", "")
                if (budgetId.isBlank()) {
                    return null
                }
                val rawRepresentation = json.optString("representation", "bar")
                val representation = if (rawRepresentation == "gauge") "gauge" else "bar"
                BudgetWidgetConfiguration(budgetId, representation)
            } catch (error: Exception) {
                null
            }
        }
    }
}
