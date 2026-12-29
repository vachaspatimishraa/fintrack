package com.fintrack.app.widget

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import com.fintrack.app.R
import org.json.JSONArray
import org.json.JSONObject
import java.text.NumberFormat
import java.util.Locale
import java.util.UUID

data class WidgetThemePalette(
    val isDark: Boolean,
    val isAmoled: Boolean,
    val pageBgColor: Int,
    val cardBgColor: Int,
    val cardBgRes: Int,
    val inputBgRes: Int,
    val unselectedBgRes: Int,
    val saveBgRes: Int,
    val saveTextColor: Int,
    val textPrimary: Int,
    val textSecondary: Int,
    val incomeTextUnselected: Int,
    val expenseTextUnselected: Int,
)

data class WalletAccountSnapshot(
    val uuid: String,
    val name: String,
    val type: String,
    val balance: Double,
    val currencySymbol: String,
)

data class AppCategorySnapshot(
    val name: String,
    val icon: String,
)

data class NativeWalletWidgetConfig(
    val widgetId: Int,
    val widgetName: String,
    val accountId: String,
    val accountName: String,
    val selectedType: String = "expense",
    val lastIncomeCategory: String = "",
    val lastExpenseCategory: String = "",
) {
    fun lastCategoryForActiveType(): String {
        return if (selectedType == "income") lastIncomeCategory else lastExpenseCategory
    }
}

data class ParsedWidgetInput(
    val title: String,
    val amount: Double,
)

object WalletWidgetStorage {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val NATIVE_WIDGET_PREFS = "FinTrackWidgetPrefs"
    private const val KEY_ACCOUNTS_SNAPSHOT = "flutter.widget_accounts_snapshot"
    private const val KEY_CATEGORIES_SNAPSHOT = "flutter.widget_categories_snapshot"
    private const val KEY_THEME_SNAPSHOT = "flutter.widget_theme_snapshot"
    private const val KEY_PENDING_TRANSACTIONS = "flutter.pending_widget_transactions"
    private const val KEY_GLOBAL_LAST_INCOME_CAT = "global_last_income_category"
    private const val KEY_GLOBAL_LAST_EXPENSE_CAT = "global_last_expense_category"

    // Exact default seeded app categories & order matching CategoryRepositoryImpl.seedDefaultCategories()
    private val defaultIncomeCategories = listOf(
        AppCategorySnapshot("Salary", "💰"),
        AppCategorySnapshot("Bonus", "🎉"),
        AppCategorySnapshot("Investment", "📈"),
        AppCategorySnapshot("Business", "🏢"),
        AppCategorySnapshot("Freelance", "💻"),
        AppCategorySnapshot("Cashback", "💸"),
        AppCategorySnapshot("Gift", "🎁"),
        AppCategorySnapshot("Other Income", "💵"),
    )

    private val defaultExpenseCategories = listOf(
        AppCategorySnapshot("Transport", "🚕"),
        AppCategorySnapshot("Apparel", "🧥"),
        AppCategorySnapshot("Education", "📙"),
        AppCategorySnapshot("Snacks", "🍟"),
        AppCategorySnapshot("Food", "🌯"),
        AppCategorySnapshot("Petrol", "⛽"),
        AppCategorySnapshot("Dhobi", "👚"),
        AppCategorySnapshot("Bike", "🚲"),
        AppCategorySnapshot("Movie", "🎥"),
        AppCategorySnapshot("Groceries", "🛒"),
        AppCategorySnapshot("Bills", "🧾"),
        AppCategorySnapshot("Medical", "💊"),
        AppCategorySnapshot("Rent", "🏠"),
        AppCategorySnapshot("Drink", "🥤"),
        AppCategorySnapshot("Other", "📦"),
    )

    private val trailingAmountRegex = Regex("^(.*?)\\s+(\\d+(?:\\.\\d+)?)$")

    fun parseQuickInput(rawTitle: String, rawAmount: String): ParsedWidgetInput? {
        val trimmedTitle = rawTitle.trim()
        val trimmedAmount = rawAmount.trim()

        if (trimmedAmount.isNotEmpty()) {
            val amount = trimmedAmount.replace(",", "").toDoubleOrNull() ?: return null
            if (amount <= 0.0) return null
            return ParsedWidgetInput(trimmedTitle, amount)
        }

        if (trimmedTitle.isEmpty()) return null

        val match = trailingAmountRegex.find(trimmedTitle)
        if (match != null) {
            val extractedTitle = match.groupValues[1].trim()
            val extractedAmount = match.groupValues[2].toDoubleOrNull()
            if (extractedAmount != null && extractedAmount > 0.0) {
                return ParsedWidgetInput(extractedTitle, extractedAmount)
            }
        }

        val standaloneAmount = trimmedTitle.replace(",", "").toDoubleOrNull()
        if (standaloneAmount != null && standaloneAmount > 0.0) {
            return ParsedWidgetInput("", standaloneAmount)
        }

        return null
    }

    fun getAccountsSnapshot(context: Context): List<WalletAccountSnapshot> {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ACCOUNTS_SNAPSHOT, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            val list = ArrayList<WalletAccountSnapshot>(arr.length())
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val uuid = obj.optString("uuid", "")
                if (uuid.isEmpty()) continue
                list.add(
                    WalletAccountSnapshot(
                        uuid = uuid,
                        name = obj.optString("name", "Wallet"),
                        type = obj.optString("type", "Cash"),
                        balance = obj.optDouble("balance", 0.0),
                        currencySymbol = obj.optString("currencySymbol", "₹"),
                    )
                )
            }
            list
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun getCategoriesForType(context: Context, type: String): List<AppCategorySnapshot> {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_CATEGORIES_SNAPSHOT, null)
        val key = if (type == "income") "income" else "expense"
        val fallback = if (type == "income") defaultIncomeCategories else defaultExpenseCategories
        if (raw.isNullOrBlank()) return fallback

        return try {
            val obj = JSONObject(raw)
            val arr = obj.optJSONArray(key) ?: return fallback
            val seen = HashSet<String>()
            val list = ArrayList<AppCategorySnapshot>(arr.length())
            for (i in 0 until arr.length()) {
                val itemObj = arr.optJSONObject(i)
                val name: String
                val icon: String
                if (itemObj != null) {
                    name = itemObj.optString("name", "").trim()
                    icon = itemObj.optString("icon", "").trim()
                } else {
                    name = arr.optString(i, "").trim()
                    icon = ""
                }
                val normalized = name.lowercase(Locale.ROOT)
                if (name.isNotEmpty() && seen.add(normalized)) {
                    list.add(AppCategorySnapshot(name = name, icon = icon))
                }
            }
            if (list.isEmpty()) fallback else list
        } catch (_: Exception) {
            fallback
        }
    }

    fun getWidgetConfig(context: Context, appWidgetId: Int): NativeWalletWidgetConfig? {
        val prefs = context.getSharedPreferences(NATIVE_WIDGET_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString("widget_$appWidgetId", null) ?: return null
        return try {
            val obj = JSONObject(raw)
            NativeWalletWidgetConfig(
                widgetId = appWidgetId,
                widgetName = obj.optString("widgetName", "Wallet"),
                accountId = obj.optString("accountId", ""),
                accountName = obj.optString("accountName", "Wallet"),
                selectedType = if (obj.optString("selectedType") == "income") "income" else "expense",
                lastIncomeCategory = obj.optString(
                    "lastIncomeCategory",
                    prefs.getString(KEY_GLOBAL_LAST_INCOME_CAT, "") ?: ""
                ),
                lastExpenseCategory = obj.optString(
                    "lastExpenseCategory",
                    prefs.getString(KEY_GLOBAL_LAST_EXPENSE_CAT, "") ?: ""
                ),
            )
        } catch (_: Exception) {
            null
        }
    }

    fun saveWidgetConfig(context: Context, config: NativeWalletWidgetConfig) {
        val prefs = context.getSharedPreferences(NATIVE_WIDGET_PREFS, Context.MODE_PRIVATE)
        val obj = JSONObject().apply {
            put("widgetId", config.widgetId)
            put("widgetName", config.widgetName)
            put("accountId", config.accountId)
            put("accountName", config.accountName)
            put("selectedType", config.selectedType)
            put("lastIncomeCategory", config.lastIncomeCategory)
            put("lastExpenseCategory", config.lastExpenseCategory)
        }
        prefs.edit().apply {
            putString("widget_${config.widgetId}", obj.toString())
            if (config.lastIncomeCategory.isNotBlank()) {
                putString(KEY_GLOBAL_LAST_INCOME_CAT, config.lastIncomeCategory)
            }
            if (config.lastExpenseCategory.isNotBlank()) {
                putString(KEY_GLOBAL_LAST_EXPENSE_CAT, config.lastExpenseCategory)
            }
            apply()
        }
    }

    fun deleteWidgetConfig(context: Context, appWidgetId: Int) {
        val prefs = context.getSharedPreferences(NATIVE_WIDGET_PREFS, Context.MODE_PRIVATE)
        prefs.edit().remove("widget_$appWidgetId").apply()
    }

    fun getGlobalLastCategory(context: Context, type: String): String {
        val prefs = context.getSharedPreferences(NATIVE_WIDGET_PREFS, Context.MODE_PRIVATE)
        return if (type == "income") {
            prefs.getString(KEY_GLOBAL_LAST_INCOME_CAT, "") ?: ""
        } else {
            prefs.getString(KEY_GLOBAL_LAST_EXPENSE_CAT, "") ?: ""
        }
    }

    fun enqueueTransactionAndUpdateSnapshot(
        context: Context,
        widgetId: Int,
        accountId: String,
        type: String,
        title: String,
        amount: Double,
        category: String,
    ) {
        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val existingQueueRaw = flutterPrefs.getString(KEY_PENDING_TRANSACTIONS, null)
        val queue = try {
            if (existingQueueRaw.isNullOrBlank()) JSONArray() else JSONArray(existingQueueRaw)
        } catch (_: Exception) {
            JSONArray()
        }

        val entry = JSONObject().apply {
            put("pendingId", UUID.randomUUID().toString())
            put("widgetId", widgetId.toString())
            put("accountId", accountId)
            put("type", type)
            put("title", title)
            put("amount", amount)
            put("category", category)
            put("createdAtMillis", System.currentTimeMillis())
        }
        queue.put(entry)

        val accountsRaw = flutterPrefs.getString(KEY_ACCOUNTS_SNAPSHOT, null)
        var updatedAccountsJson: String? = null
        if (!accountsRaw.isNullOrBlank()) {
            try {
                val arr = JSONArray(accountsRaw)
                for (i in 0 until arr.length()) {
                    val acc = arr.optJSONObject(i) ?: continue
                    if (acc.optString("uuid") == accountId) {
                        val current = acc.optDouble("balance", 0.0)
                        val delta = if (type == "income") amount else -amount
                        acc.put("balance", current + delta)
                        break
                    }
                }
                updatedAccountsJson = arr.toString()
            } catch (_: Exception) {
                updatedAccountsJson = null
            }
        }

        flutterPrefs.edit().apply {
            putString(KEY_PENDING_TRANSACTIONS, queue.toString())
            if (updatedAccountsJson != null) {
                putString(KEY_ACCOUNTS_SNAPSHOT, updatedAccountsJson)
            }
            commit()
        }
    }

    fun resolveThemePalette(context: Context): WidgetThemePalette {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_THEME_SNAPSHOT, null)
        var themeMode = "system"
        var amoledMode = false
        if (!raw.isNullOrBlank()) {
            try {
                val obj = JSONObject(raw)
                themeMode = obj.optString("themeMode", "system").lowercase(Locale.ROOT)
                amoledMode = obj.optBoolean("amoledMode", false)
            } catch (_: Exception) {
                themeMode = "system"
            }
        }

        val systemIsDark = (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES

        val effectiveDark = when (themeMode) {
            "light" -> false
            "dark", "amoled" -> true
            else -> systemIsDark
        }
        val effectiveAmoled = effectiveDark && (amoledMode || themeMode == "amoled")

        return if (!effectiveDark) {
            WidgetThemePalette(
                isDark = false,
                isAmoled = false,
                pageBgColor = Color.parseColor("#F8FAFC"),
                cardBgColor = Color.WHITE,
                cardBgRes = R.drawable.widget_card_bg,
                inputBgRes = R.drawable.widget_input_box_bg,
                unselectedBgRes = R.drawable.widget_toggle_unselected_bg,
                saveBgRes = R.drawable.widget_save_btn_bg,
                saveTextColor = Color.WHITE,
                textPrimary = Color.parseColor("#0F172A"),
                textSecondary = Color.parseColor("#64748B"),
                incomeTextUnselected = Color.parseColor("#15803D"),
                expenseTextUnselected = Color.parseColor("#B91C1C"),
            )
        } else {
            WidgetThemePalette(
                isDark = true,
                isAmoled = effectiveAmoled,
                pageBgColor = if (effectiveAmoled) Color.BLACK else Color.parseColor("#0B101E"),
                cardBgColor = if (effectiveAmoled) Color.BLACK else Color.parseColor("#161F30"),
                cardBgRes = if (effectiveAmoled) R.drawable.widget_card_bg_amoled else R.drawable.widget_card_bg_dark,
                inputBgRes = R.drawable.widget_input_box_bg_dark,
                unselectedBgRes = R.drawable.widget_toggle_unselected_bg_dark,
                saveBgRes = R.drawable.widget_save_btn_bg_dark,
                saveTextColor = Color.parseColor("#0F172A"),
                textPrimary = Color.parseColor("#F8FAFC"),
                textSecondary = Color.parseColor("#94A3B8"),
                incomeTextUnselected = Color.parseColor("#4ADE80"),
                expenseTextUnselected = Color.parseColor("#F87171"),
            )
        }
    }

    fun formatCurrency(symbol: String, amount: Double): String {
        val formatter = NumberFormat.getNumberInstance(Locale.getDefault()).apply {
            minimumFractionDigits = 2
            maximumFractionDigits = 2
        }
        return "$symbol${formatter.format(amount)}"
    }
}
