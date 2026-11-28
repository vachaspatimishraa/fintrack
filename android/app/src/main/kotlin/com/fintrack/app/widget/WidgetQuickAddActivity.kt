package com.fintrack.app.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import com.fintrack.app.R

/**
 * Floating translucent quick-entry dialog shown when tapping any 1x1 wallet widget.
 * Matches the app's active Light / Dark / AMOLED / System theme dynamically.
 */
class WidgetQuickAddActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var selectedType = "expense"
    private var selectedCategory: AppCategorySnapshot? = null
    private var config: NativeWalletWidgetConfig? = null
    private var boundAccount: WalletAccountSnapshot? = null
    private var isSaving = false
    private lateinit var palette: WidgetThemePalette

    private lateinit var btnIncome: TextView
    private lateinit var btnExpense: TextView
    private lateinit var etAmount: EditText
    private lateinit var etTitle: EditText
    private lateinit var tvSelectedCategoryBanner: TextView
    private lateinit var llCategoryGrid: LinearLayout

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_widget_quick_add)

        window.setSoftInputMode(
            WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE or
                WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        )

        appWidgetId = intent?.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID

        palette = WalletWidgetStorage.resolveThemePalette(this)

        val cardView = findViewById<View>(R.id.quickAddCard)
        val maxPx = (520 * resources.displayMetrics.density).toInt()
        if (resources.displayMetrics.widthPixels > maxPx) {
            cardView.layoutParams = cardView.layoutParams.apply { width = maxPx }
        }

        val loadedConfig = if (appWidgetId != AppWidgetManager.INVALID_APPWIDGET_ID) {
            WalletWidgetStorage.getWidgetConfig(this, appWidgetId)
        } else {
            null
        }

        if (loadedConfig == null || loadedConfig.accountId.isBlank()) {
            val configureIntent = Intent(this, WidgetConfigureActivity::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_CONFIGURE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            }
            startActivity(configureIntent)
            finish()
            return
        }

        config = loadedConfig
        val accounts = WalletWidgetStorage.getAccountsSnapshot(this)
        boundAccount = accounts.firstOrNull { it.uuid == loadedConfig.accountId }

        val tvWidgetName = findViewById<TextView>(R.id.tvQuickAddWidgetName)
        val tvWalletInfo = findViewById<TextView>(R.id.tvQuickAddWalletInfo)
        val tvAmountLabel = findViewById<TextView>(R.id.tvQuickAddAmountLabel)
        val tvTitleLabel = findViewById<TextView>(R.id.tvQuickAddTitleLabel)
        val btnClose = findViewById<TextView>(R.id.btnQuickAddClose)
        val backdrop = findViewById<View>(R.id.quickAddBackdrop)
        btnIncome = findViewById(R.id.btnQuickAddIncome)
        btnExpense = findViewById(R.id.btnQuickAddExpense)
        etAmount = findViewById(R.id.etQuickAddAmount)
        etTitle = findViewById(R.id.etQuickAddTitle)
        tvSelectedCategoryBanner = findViewById(R.id.tvSelectedCategoryBanner)
        llCategoryGrid = findViewById(R.id.llQuickAddCategoryGrid)
        val btnSave = findViewById<Button>(R.id.btnQuickAddSaveTransaction)

        // Apply active app theme palette
        cardView.setBackgroundResource(palette.cardBgRes)
        tvWidgetName.setTextColor(palette.textPrimary)
        tvWalletInfo.setTextColor(palette.textSecondary)
        tvAmountLabel.setTextColor(palette.textSecondary)
        tvTitleLabel.setTextColor(palette.textSecondary)
        btnClose.setTextColor(palette.textSecondary)
        etAmount.setBackgroundResource(palette.inputBgRes)
        etAmount.setTextColor(palette.textPrimary)
        etAmount.setHintTextColor(palette.textSecondary)
        etTitle.setBackgroundResource(palette.inputBgRes)
        etTitle.setTextColor(palette.textPrimary)
        etTitle.setHintTextColor(palette.textSecondary)
        btnSave.setBackgroundResource(palette.saveBgRes)
        btnSave.setTextColor(palette.saveTextColor)

        tvWidgetName.text = loadedConfig.widgetName
        val symbol = boundAccount?.currencySymbol ?: "₹"
        val walletText = boundAccount?.let {
            "${it.name} • ${WalletWidgetStorage.formatCurrency(it.currencySymbol, it.balance)}"
        } ?: loadedConfig.accountName
        tvWalletInfo.text = "Wallet: $walletText"

        selectedType = loadedConfig.selectedType
        refreshTypeAndCategories()

        btnClose.setOnClickListener { finish() }
        backdrop.setOnClickListener { finish() }

        btnIncome.setOnClickListener {
            if (selectedType != "income") {
                selectedType = "income"
                refreshTypeAndCategories()
            }
        }
        btnExpense.setOnClickListener {
            if (selectedType != "expense") {
                selectedType = "expense"
                refreshTypeAndCategories()
            }
        }

        etAmount.requestFocus()

        btnSave.setOnClickListener {
            if (isSaving) return@setOnClickListener

            val chosenCategory = selectedCategory
            if (chosenCategory == null) {
                tvSelectedCategoryBanner.setBackgroundResource(R.drawable.widget_expense_selected_bg)
                tvSelectedCategoryBanner.setTextColor(Color.WHITE)
                tvSelectedCategoryBanner.text = "⚠ Category Required — Tap a category below"
                Toast.makeText(this, "Please select a category", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }

            val parsed = WalletWidgetStorage.parseQuickInput(
                rawTitle = etTitle.text.toString(),
                rawAmount = etAmount.text.toString(),
            )
            if (parsed == null) {
                etAmount.error = "Enter a valid amount (e.g. 150)"
                etAmount.requestFocus()
                return@setOnClickListener
            }

            isSaving = true
            btnSave.isEnabled = false

            val updatedCfg = loadedConfig.copy(
                selectedType = selectedType,
                lastIncomeCategory = if (selectedType == "income") chosenCategory.name else loadedConfig.lastIncomeCategory,
                lastExpenseCategory = if (selectedType == "expense") chosenCategory.name else loadedConfig.lastExpenseCategory,
            )
            WalletWidgetStorage.saveWidgetConfig(this, updatedCfg)

            WalletWidgetStorage.enqueueTransactionAndUpdateSnapshot(
                context = this,
                widgetId = appWidgetId,
                accountId = loadedConfig.accountId,
                type = selectedType,
                title = parsed.title,
                amount = parsed.amount,
                category = chosenCategory.name,
            )

            WalletWidgetProvider.refreshAllWidgets(this)
            WidgetBackgroundFlusher.flush(applicationContext)

            val formatted = WalletWidgetStorage.formatCurrency(symbol, parsed.amount)
            val actionWord = if (selectedType == "income") "Added income" else "Saved expense"
            val labelPart = if (parsed.title.isNotEmpty()) "${parsed.title} • " else ""
            Toast.makeText(
                applicationContext,
                "$actionWord $formatted ($labelPart${chosenCategory.name}) to ${loadedConfig.widgetName}",
                Toast.LENGTH_SHORT,
            ).show()
            finish()
        }
    }

    private fun refreshTypeAndCategories() {
        val activeConfig = config ?: return
        if (selectedType == "income") {
            btnIncome.setBackgroundResource(R.drawable.widget_income_selected_bg)
            btnIncome.setTextColor(Color.WHITE)
            btnExpense.setBackgroundResource(palette.unselectedBgRes)
            btnExpense.setTextColor(palette.expenseTextUnselected)
        } else {
            btnIncome.setBackgroundResource(palette.unselectedBgRes)
            btnIncome.setTextColor(palette.incomeTextUnselected)
            btnExpense.setBackgroundResource(R.drawable.widget_expense_selected_bg)
            btnExpense.setTextColor(Color.WHITE)
        }

        val categories = WalletWidgetStorage.getCategoriesForType(this, selectedType)
        val rememberedName = if (selectedType == "income") {
            activeConfig.lastIncomeCategory.ifBlank {
                WalletWidgetStorage.getGlobalLastCategory(this, "income")
            }
        } else {
            activeConfig.lastExpenseCategory.ifBlank {
                WalletWidgetStorage.getGlobalLastCategory(this, "expense")
            }
        }

        selectedCategory = if (rememberedName.isNotBlank()) {
            categories.firstOrNull { it.name.equals(rememberedName, ignoreCase = true) }
        } else {
            null
        }

        updateSelectedCategoryBanner()
        renderCategoryGrid(categories)
    }

    private fun updateSelectedCategoryBanner() {
        val current = selectedCategory
        if (current == null) {
            tvSelectedCategoryBanner.setBackgroundResource(palette.inputBgRes)
            tvSelectedCategoryBanner.setTextColor(palette.textSecondary)
            tvSelectedCategoryBanner.text = "Selected Category *: Tap one below"
        } else {
            tvSelectedCategoryBanner.setBackgroundResource(
                if (selectedType == "income") {
                    R.drawable.widget_income_selected_bg
                } else {
                    R.drawable.widget_expense_selected_bg
                }
            )
            tvSelectedCategoryBanner.setTextColor(Color.WHITE)
            val display = if (current.icon.isNotBlank()) "${current.icon} ${current.name}" else current.name
            tvSelectedCategoryBanner.text = "✓ Selected Category: $display"
        }
    }

    private fun renderCategoryGrid(categories: List<AppCategorySnapshot>) {
        llCategoryGrid.removeAllViews()
        val density = resources.displayMetrics.density
        val minHeightPx = (48 * density).toInt()
        val gapPx = (6 * density).toInt()

        var rowLayout: LinearLayout? = null
        val columns = 3
        categories.forEachIndexed { index, category ->
            if (index % columns == 0) {
                rowLayout = LinearLayout(this).apply {
                    orientation = LinearLayout.HORIZONTAL
                    layoutParams = LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT,
                        LinearLayout.LayoutParams.WRAP_CONTENT,
                    ).apply {
                        if (index > 0) topMargin = gapPx
                    }
                }
                llCategoryGrid.addView(rowLayout)
            }

            val isSelected = selectedCategory?.name?.equals(category.name, ignoreCase = true) == true
            val itemView = TextView(this).apply {
                layoutParams = LinearLayout.LayoutParams(
                    0,
                    minHeightPx,
                    1f,
                ).apply {
                    val col = index % columns
                    if (col > 0) marginStart = gapPx / 2
                    if (col < columns - 1) marginEnd = gapPx / 2
                }
                gravity = Gravity.CENTER
                maxLines = 1
                ellipsize = TextUtils.TruncateAt.END
                setPadding((6 * density).toInt(), 0, (6 * density).toInt(), 0)
                textSize = 12f
                text = if (category.icon.isNotBlank()) {
                    "${category.icon} ${category.name}"
                } else {
                    category.name
                }
                if (isSelected) {
                    setBackgroundResource(
                        if (selectedType == "income") {
                            R.drawable.widget_income_selected_bg
                        } else {
                            R.drawable.widget_expense_selected_bg
                        }
                    )
                    setTextColor(Color.WHITE)
                    setTypeface(null, Typeface.BOLD)
                } else {
                    setBackgroundResource(palette.unselectedBgRes)
                    setTextColor(palette.textPrimary)
                    setTypeface(null, Typeface.NORMAL)
                }
                setOnClickListener {
                    selectedCategory = category
                    updateSelectedCategoryBanner()
                    renderCategoryGrid(categories)
                }
            }
            rowLayout?.addView(itemView)
        }

        val remainder = categories.size % columns
        if (remainder != 0) {
            for (i in 0 until (columns - remainder)) {
                val spacer = View(this).apply {
                    layoutParams = LinearLayout.LayoutParams(0, minHeightPx, 1f).apply {
                        marginStart = gapPx / 2
                    }
                }
                rowLayout?.addView(spacer)
            }
        }
    }
}
