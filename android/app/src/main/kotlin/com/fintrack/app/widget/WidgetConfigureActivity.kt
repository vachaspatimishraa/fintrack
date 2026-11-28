package com.fintrack.app.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.EditText
import android.widget.Spinner
import android.widget.TextView
import android.widget.Toast
import com.fintrack.app.R

class WidgetConfigureActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var accounts: List<WalletAccountSnapshot> = emptyList()
    private var lastAutoFilledName = ""

    private lateinit var spinnerWallet: Spinner
    private lateinit var etWidgetName: EditText
    private lateinit var btnSave: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        setContentView(R.layout.activity_widget_configure)

        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        val palette = WalletWidgetStorage.resolveThemePalette(this)
        val scrollView = findViewById<View>(R.id.configureScrollView)
        val cardView = findViewById<View>(R.id.configureCard)
        val tvTitle = findViewById<TextView>(R.id.tvConfigureTitle)
        val tvSubtitle = findViewById<TextView>(R.id.tvConfigureSubtitle)
        val tvWalletLabel = findViewById<TextView>(R.id.tvConfigureWalletLabel)
        val tvNameLabel = findViewById<TextView>(R.id.tvConfigureNameLabel)
        val tvEmptyNotice = findViewById<TextView>(R.id.tvConfigureEmptyNotice)
        spinnerWallet = findViewById(R.id.spinnerConfigureWallet)
        etWidgetName = findViewById(R.id.etConfigureWidgetName)
        btnSave = findViewById(R.id.btnConfigureSave)
        val btnCancel = findViewById<Button>(R.id.btnConfigureCancel)

        scrollView.setBackgroundColor(palette.pageBgColor)
        cardView.setBackgroundResource(palette.cardBgRes)
        tvTitle.setTextColor(palette.textPrimary)
        tvSubtitle.setTextColor(palette.textSecondary)
        tvWalletLabel.setTextColor(palette.textSecondary)
        tvNameLabel.setTextColor(palette.textSecondary)
        spinnerWallet.setBackgroundResource(palette.inputBgRes)
        etWidgetName.setBackgroundResource(palette.inputBgRes)
        etWidgetName.setTextColor(palette.textPrimary)
        etWidgetName.setHintTextColor(palette.textSecondary)
        btnCancel.setBackgroundResource(palette.unselectedBgRes)
        btnCancel.setTextColor(palette.textPrimary)
        btnSave.setBackgroundResource(palette.saveBgRes)
        btnSave.setTextColor(palette.saveTextColor)

        val maxPx = (540 * resources.displayMetrics.density).toInt()
        if (resources.displayMetrics.widthPixels > maxPx) {
            cardView.layoutParams = cardView.layoutParams.apply { width = maxPx }
        }

        accounts = WalletWidgetStorage.getAccountsSnapshot(this)
        val existingConfig = WalletWidgetStorage.getWidgetConfig(this, appWidgetId)

        if (accounts.isEmpty()) {
            tvEmptyNotice.visibility = View.VISIBLE
            btnSave.isEnabled = false
            btnSave.alpha = 0.5f
        } else {
            val labels = accounts.map {
                "${it.name} (${WalletWidgetStorage.formatCurrency(it.currencySymbol, it.balance)})"
            }
            spinnerWallet.adapter = object : ArrayAdapter<String>(
                this,
                android.R.layout.simple_spinner_dropdown_item,
                labels,
            ) {
                override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
                    val v = super.getView(position, convertView, parent) as TextView
                    v.setTextColor(palette.textPrimary)
                    return v
                }

                override fun getDropDownView(position: Int, convertView: View?, parent: ViewGroup): View {
                    val v = super.getDropDownView(position, convertView, parent) as TextView
                    v.setBackgroundColor(palette.cardBgColor)
                    v.setTextColor(palette.textPrimary)
                    return v
                }
            }

            val initialIndex = existingConfig?.let { cfg ->
                accounts.indexOfFirst { it.uuid == cfg.accountId }.takeIf { it >= 0 }
            } ?: 0
            spinnerWallet.setSelection(initialIndex)

            if (existingConfig != null) {
                etWidgetName.setText(existingConfig.widgetName)
                lastAutoFilledName = existingConfig.widgetName
            } else {
                val defaultName = accounts[initialIndex].name
                etWidgetName.setText(defaultName)
                lastAutoFilledName = defaultName
            }

            spinnerWallet.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
                override fun onItemSelected(parent: AdapterView<*>?, view: View?, pos: Int, id: Long) {
                    val walletName = accounts.getOrNull(pos)?.name ?: return
                    val currentText = etWidgetName.text.toString().trim()
                    if (currentText.isEmpty() || currentText == lastAutoFilledName) {
                        etWidgetName.setText(walletName)
                        lastAutoFilledName = walletName
                    }
                }

                override fun onNothingSelected(parent: AdapterView<*>?) {}
            }
        }

        btnCancel.setOnClickListener { finish() }

        btnSave.setOnClickListener {
            if (accounts.isEmpty()) {
                Toast.makeText(this, "Create a wallet inside FinTrack first.", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }
            val selectedAccount = accounts[spinnerWallet.selectedItemPosition]
            val widgetName = etWidgetName.text.toString().trim().ifEmpty { selectedAccount.name }

            val updatedConfig = NativeWalletWidgetConfig(
                widgetId = appWidgetId,
                widgetName = widgetName,
                accountId = selectedAccount.uuid,
                accountName = selectedAccount.name,
                selectedType = existingConfig?.selectedType ?: "expense",
                lastIncomeCategory = existingConfig?.lastIncomeCategory ?: "",
                lastExpenseCategory = existingConfig?.lastExpenseCategory ?: "",
            )

            WalletWidgetStorage.saveWidgetConfig(this, updatedConfig)
            WalletWidgetProvider.updateAppWidget(
                this,
                AppWidgetManager.getInstance(this),
                appWidgetId,
            )

            val resultValue = Intent().apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            }
            setResult(RESULT_OK, resultValue)
            finish()
        }
    }
}
