package com.example.lullabay

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONArray
import java.time.Instant
import java.time.LocalDateTime
import java.time.OffsetDateTime
import java.time.ZoneId
import java.time.format.DateTimeParseException

/**
 * Home-screen-only widget backed by the existing local care-entry JSON.
 * It reads only feeding.startedAt and never writes or interprets log records.
 */
class CareFeedingWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { appWidgetId ->
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            refresh(context)
        }
    }

    companion object {
        // CareEntryRepository uses SharedPreferences.getInstance(): its Android legacy
        // store is FlutterSharedPreferences and its default Dart-key prefix is flutter.
        private const val FLUTTER_SHARED_PREFERENCES = "FlutterSharedPreferences"
        private const val FLUTTER_KEY_PREFIX = "flutter."
        private const val CARE_ENTRIES_KEY =
            FLUTTER_KEY_PREFIX + "lullabay_care_entries_v1"
        private const val WIDGET_ENABLED_KEY =
            FLUTTER_KEY_PREFIX + "lullabay.care_feeding_widget_enabled.v1"

        /** Refreshes every placed instance after a local log or opt-in change. */
        @JvmStatic
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val provider = ComponentName(context, CareFeedingWidgetProvider::class.java)
            manager.getAppWidgetIds(provider).forEach { appWidgetId ->
                updateWidget(context, manager, appWidgetId)
            }
        }

        /** Starts the Android add-widget flow when the current launcher supports it. */
        @JvmStatic
        fun requestPin(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val manager = AppWidgetManager.getInstance(context)
            if (!manager.isRequestPinAppWidgetSupported) return false
            return manager.requestPinAppWidget(
                ComponentName(context, CareFeedingWidgetProvider::class.java),
                null,
                null,
            )
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val views = RemoteViews(context.packageName, R.layout.care_feeding_widget)
            val preferences = context.getSharedPreferences(
                FLUTTER_SHARED_PREFERENCES,
                Context.MODE_PRIVATE,
            )
            val enabled = preferences.getBoolean(WIDGET_ENABLED_KEY, false)

            views.setViewVisibility(R.id.care_feeding_widget_elapsed, android.view.View.GONE)
            views.setViewVisibility(R.id.care_feeding_widget_status, android.view.View.VISIBLE)

            if (!enabled) {
                views.setTextViewText(
                    R.id.care_feeding_widget_status,
                    context.getString(R.string.care_feeding_widget_disabled),
                )
            } else {
                val latestFeedingMillis = latestFeedingStartedAtMillis(
                    preferences.getString(CARE_ENTRIES_KEY, null),
                )
                if (latestFeedingMillis == null) {
                    views.setTextViewText(
                        R.id.care_feeding_widget_status,
                        context.getString(R.string.care_feeding_widget_no_entry),
                    )
                } else {
                    val nowMillis = System.currentTimeMillis()
                    if (latestFeedingMillis > nowMillis) {
                        views.setTextViewText(
                            R.id.care_feeding_widget_status,
                            context.getString(R.string.care_feeding_widget_time_unavailable),
                        )
                    } else {
                        val elapsedMillis = nowMillis - latestFeedingMillis
                        val base = SystemClock.elapsedRealtime() - elapsedMillis
                        views.setViewVisibility(R.id.care_feeding_widget_status, android.view.View.GONE)
                        views.setViewVisibility(R.id.care_feeding_widget_elapsed, android.view.View.VISIBLE)
                        views.setChronometer(
                            R.id.care_feeding_widget_elapsed,
                            base,
                            context.resources.getString(
                                R.string.care_feeding_widget_chronometer_format,
                            ),
                            true,
                        )
                    }
                }
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val launchPendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.care_feeding_widget_root, launchPendingIntent)
            manager.updateAppWidget(appWidgetId, views)
        }

        private fun latestFeedingStartedAtMillis(rawJson: String?): Long? {
            if (rawJson.isNullOrBlank()) return null
            return try {
                val entries = JSONArray(rawJson)
                var latest: Long? = null
                for (index in 0 until entries.length()) {
                    val entry = entries.optJSONObject(index) ?: continue
                    if (entry.optString("type", "") != "feeding") continue
                    val startedAt = parseStartedAtMillis(entry.optString("startedAt", ""))
                        ?: continue
                    if (latest == null || startedAt > latest) latest = startedAt
                }
                latest
            } catch (_: Exception) {
                // A malformed store must not crash the widget or expose partial details.
                null
            }
        }

        /** Dart local DateTime strings have no zone; UTC/offset values are handled too. */
        private fun parseStartedAtMillis(value: String): Long? {
            if (value.isBlank()) return null
            return try {
                Instant.parse(value).toEpochMilli()
            } catch (_: DateTimeParseException) {
                try {
                    OffsetDateTime.parse(value).toInstant().toEpochMilli()
                } catch (_: DateTimeParseException) {
                    try {
                        LocalDateTime.parse(value)
                            .atZone(ZoneId.systemDefault())
                            .toInstant()
                            .toEpochMilli()
                    } catch (_: DateTimeParseException) {
                        null
                    }
                }
            }
        }
    }
}
