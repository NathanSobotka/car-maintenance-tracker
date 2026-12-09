package com.nathansobotka.car_vitals

import android.app.Activity
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import java.io.File

/**
 * The home screen widgets. Flutter draws each placed widget to a PNG (see
 * lib/widgets_home/home_widgets.dart) and tells this side where it is and
 * what a tap opens. Android shows the picture; nothing here draws content.
 *
 * Four providers, one per size, so the Android widget picker lists four
 * entries. Which of the 17 designs a placed widget shows, and its look, are
 * chosen in the app and can be changed at any time.
 */
object HomeWidgets {
    const val ACTION_CHANGED = "com.nathansobotka.car_vitals.WIDGETS_CHANGED"
    const val EXTRA_TAP = "car_vitals_widget_tap"
    const val EXTRA_CONFIGURE = "car_vitals_widget_configure"
    const val EXTRA_PIN_TOKEN = "car_vitals_pin_token"

    private const val PREFS = "car_vitals_widgets"

    /** Provider class to size name, for example "4x2". */
    val providers: Map<Class<out AppWidgetProvider>, String> = mapOf(
        CarWidget4x2::class.java to "4x2",
        CarWidget4x1::class.java to "4x1",
        CarWidget2x2::class.java to "2x2",
        CarWidget2x3::class.java to "2x3",
    )

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Every placed widget: id, size and the pin token it was added with. */
    fun list(context: Context): List<Map<String, Any?>> {
        val manager = AppWidgetManager.getInstance(context)
        val p = prefs(context)
        return providers.flatMap { (cls, size) ->
            manager.getAppWidgetIds(ComponentName(context, cls)).map { id ->
                mapOf("id" to id, "size" to size, "token" to p.getString("token_$id", null))
            }
        }
    }

    /** Saves what Flutter drew for each widget and shows it. */
    fun apply(context: Context, items: List<Map<String, Any?>>) {
        val e = prefs(context).edit()
        val ids = mutableListOf<Int>()
        for (item in items) {
            val id = (item["id"] as Number).toInt()
            ids += id
            e.putString("path_$id", item["path"] as String?)
            e.putString("tap_$id", item["tap"] as String?)
            @Suppress("UNCHECKED_CAST")
            val actions = item["actions"] as List<String>?
            if (actions == null) e.remove("actions_$id") else e.putString("actions_$id", JSONArray(actions).toString())
        }
        e.apply()
        val manager = AppWidgetManager.getInstance(context)
        for (id in ids) manager.updateAppWidget(id, views(context, id))
    }

    fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for ((cls, _) in providers) {
            for (id in manager.getAppWidgetIds(ComponentName(context, cls))) {
                manager.updateAppWidget(id, views(context, id))
            }
        }
    }

    fun forget(context: Context, ids: IntArray) {
        val p = prefs(context)
        val e = p.edit()
        for (id in ids) {
            p.getString("path_$id", null)?.let { runCatching { File(it).delete() } }
            for (k in listOf("path_", "tap_", "actions_", "token_")) e.remove("$k$id")
        }
        e.apply()
        changed(context)
    }

    fun rememberToken(context: Context, id: Int, token: String) {
        prefs(context).edit().putString("token_$id", token).apply()
        changed(context)
    }

    /** Tells a running app to redraw: a widget was added or removed. */
    fun changed(context: Context) {
        context.sendBroadcast(Intent(ACTION_CHANGED).setPackage(context.packageName))
    }

    /** Asks the launcher to add a widget of [size]. False if it cannot. */
    fun pin(context: Context, size: String, token: String): Boolean {
        val manager = AppWidgetManager.getInstance(context)
        if (!manager.isRequestPinAppWidgetSupported) return false
        val cls = providers.entries.firstOrNull { it.value == size }?.key ?: return false
        val callback = PendingIntent.getBroadcast(
            context,
            token.hashCode(),
            Intent(context, WidgetPinnedReceiver::class.java).putExtra(EXTRA_PIN_TOKEN, token),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
        )
        return manager.requestPinAppWidget(ComponentName(context, cls), null, callback)
    }

    private fun openApp(context: Context, requestCode: Int, extras: Bundle): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtras(extras)
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private val actionIds = intArrayOf(R.id.widget_action_0, R.id.widget_action_1, R.id.widget_action_2, R.id.widget_action_3)

    fun views(context: Context, id: Int): RemoteViews {
        val p = prefs(context)
        val v = RemoteViews(context.packageName, R.layout.car_widget)
        val path = p.getString("path_$id", null)
        val bitmap = path?.let { runCatching { BitmapFactory.decodeFile(it) }.getOrNull() }
        if (bitmap == null) {
            // Not drawn yet: placed while the app was closed, or its file is gone.
            v.setViewVisibility(R.id.widget_image, View.GONE)
            v.setViewVisibility(R.id.widget_empty, View.VISIBLE)
            v.setViewVisibility(R.id.widget_actions, View.GONE)
            v.setOnClickPendingIntent(
                R.id.widget_root,
                openApp(context, id * 8, Bundle().apply { putInt(EXTRA_CONFIGURE, id) }),
            )
            return v
        }
        v.setViewVisibility(R.id.widget_image, View.VISIBLE)
        v.setViewVisibility(R.id.widget_empty, View.GONE)
        v.setImageViewBitmap(R.id.widget_image, bitmap)
        val tap = p.getString("tap_$id", null) ?: ""
        v.setOnClickPendingIntent(
            R.id.widget_root,
            openApp(context, id * 8, Bundle().apply { putString(EXTRA_TAP, tap) }),
        )
        val actions = p.getString("actions_$id", null)?.let { s ->
            val a = JSONArray(s)
            List(a.length()) { a.getString(it) }
        }
        if (actions.isNullOrEmpty()) {
            v.setViewVisibility(R.id.widget_actions, View.GONE)
        } else {
            v.setViewVisibility(R.id.widget_actions, View.VISIBLE)
            actionIds.forEachIndexed { i, viewId ->
                val a = actions.getOrNull(i)
                if (a == null) {
                    v.setViewVisibility(viewId, View.GONE)
                } else {
                    v.setViewVisibility(viewId, View.VISIBLE)
                    v.setOnClickPendingIntent(
                        viewId,
                        openApp(context, id * 8 + 1 + i, Bundle().apply { putString(EXTRA_TAP, a) }),
                    )
                }
            }
        }
        return v
    }
}

/** One provider per size; the design inside is chosen in the app. */
abstract class CarWidgetBase : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, HomeWidgets.views(context, id))
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        HomeWidgets.forget(context, ids)
    }

    override fun onEnabled(context: Context) {
        HomeWidgets.changed(context)
    }
}

class CarWidget4x2 : CarWidgetBase()
class CarWidget4x1 : CarWidgetBase()
class CarWidget2x2 : CarWidgetBase()
class CarWidget2x3 : CarWidgetBase()

/** The launcher added a widget the app asked for: remember which design. */
class WidgetPinnedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val token = intent.getStringExtra(HomeWidgets.EXTRA_PIN_TOKEN)
        if (id != AppWidgetManager.INVALID_APPWIDGET_ID && token != null) {
            HomeWidgets.rememberToken(context, id, token)
        }
    }
}

/**
 * Opened by the launcher when a widget is placed from the widget picker, and
 * again from the widget's Settings on a long press. Says yes at once, so the
 * widget stays even if the app is closed without saving, then opens the
 * app's editor for that widget.
 */
class WidgetConfigureActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val id = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) {
            setResult(RESULT_CANCELED)
            finish()
            return
        }
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id))
        startActivity(
            Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(HomeWidgets.EXTRA_CONFIGURE, id),
        )
        if (Build.VERSION.SDK_INT >= 34) overrideActivityTransition(OVERRIDE_TRANSITION_OPEN, 0, 0)
        finish()
    }
}
