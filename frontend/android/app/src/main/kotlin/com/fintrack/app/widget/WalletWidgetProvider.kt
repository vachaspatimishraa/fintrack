package com.fintrack.app.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import com.fintrack.app.R

class WalletWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == Intent.ACTION_CONFIGURATION_CHANGED) {
            refreshAllWidgets(context)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        for (appWidgetId in appWidgetIds) {
            WalletWidgetStorage.deleteWidgetConfig(context, appWidgetId)
        }
    }

    companion object {
        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, WalletWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(componentName)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val config = WalletWidgetStorage.getWidgetConfig(context, appWidgetId)
            val accounts = WalletWidgetStorage.getAccountsSnapshot(context)
            val matchedAccount = accounts.firstOrNull { it.uuid == config?.accountId }
            val palette = WalletWidgetStorage.resolveThemePalette(context)

            val views = RemoteViews(context.packageName, R.layout.wallet_quick_add_widget)

            val widgetTitle = config?.widgetName?.ifBlank { null }
                ?: matchedAccount?.name
                ?: "Wallet"

            views.setInt(R.id.widgetRoot, "setBackgroundResource", palette.cardBgRes)
            views.setTextColor(R.id.tvWidgetName, palette.textPrimary)
            views.setTextViewText(R.id.tvWidgetName, widgetTitle)
            views.setOnClickPendingIntent(
                R.id.widgetRoot,
                buildQuickAddPendingIntent(context, appWidgetId),
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun buildQuickAddPendingIntent(
            context: Context,
            appWidgetId: Int,
        ): PendingIntent {
            val intent = Intent(context, WidgetQuickAddActivity::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            return PendingIntent.getActivity(
                context,
                appWidgetId * 10 + 1,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
