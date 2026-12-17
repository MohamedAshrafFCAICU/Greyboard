package com.fcai.greyboard

import android.Manifest
import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Extends [FlutterFragmentActivity] (required by `local_auth` biometrics) and hosts:
 * 1. `com.fcai.greyboard/theme` — syncs native Android night mode & pre-API 31
 *    window background so the cold-start native splash matches the active in-app theme.
 * 2. `com.fcai.greyboard/notifications_launch` — clears stale local-notification
 *    launch intents so tapping recents/rotation never re-triggers old notification routes.
 * 3. `com.fcai.greyboard/window_security` — toggles Android `FLAG_SECURE` for
 *    recording-restricted media/meetings (`preventRecording == true`).
 */
class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val THEME_CHANNEL = "com.fcai.greyboard/theme"
        private const val PREFS_NAME = "greyboard_native_theme"
        private const val KEY_THEME_MODE = "theme_mode"

        private const val MODE_LIGHT = "light"
        private const val MODE_OLED = "oled"
        private const val MODE_OBSIDIAN_PLUM = "obsidianPlum"
        private const val MODE_WARM_ESPRESSO = "warmEspresso"
        private const val MODE_MIDNIGHT_NORDIC = "midnightNordic"
        private const val MODE_SYSTEM = "system"

        private const val COLOR_LIGHT = 0xFFF5F6F8.toInt()
        private const val COLOR_OLED = Color.BLACK
        private const val COLOR_OBSIDIAN_PLUM = 0xFF17151C.toInt()
        private const val COLOR_WARM_ESPRESSO = 0xFF211B1A.toInt()
        private const val COLOR_MIDNIGHT_NORDIC = 0xFF111522.toInt()

        private const val NOTIFICATIONS_LAUNCH_CHANNEL =
            "com.fcai.greyboard/notifications_launch"
        private const val METHOD_CLEAR_LAUNCH_INTENT =
            "clearLaunchNotificationIntent"
        private const val ACTION_SELECT_NOTIFICATION = "SELECT_NOTIFICATION"
        private const val ACTION_SELECT_FOREGROUND_NOTIFICATION =
            "SELECT_FOREGROUND_NOTIFICATION"

        private const val WINDOW_SECURITY_CHANNEL =
            "com.fcai.greyboard/window_security"
        private const val METHOD_SET_SECURE_SCREEN = "setSecureScreen"

        private const val DEVICE_INFO_CHANNEL =
            "com.fcai.greyboard/device_info"
        private const val METHOD_GET_DEVICE_NAME = "getDeviceName"

        private const val MEDIA_PERMISSIONS_CHANNEL =
            "com.fcai.greyboard/media_permissions"
        private const val METHOD_CHECK_LIVE_PERMISSIONS =
            "checkLiveSessionPermissions"
        private const val METHOD_REQUEST_LIVE_PERMISSIONS =
            "requestLiveSessionPermissions"
        private const val LIVE_SESSION_PERMISSIONS_REQUEST_CODE = 9401
    }

    private var pendingLivePermissionsResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val savedMode = normalizeMode(prefs.getString(KEY_THEME_MODE, MODE_SYSTEM))
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            applyWindowBackgroundColor(savedMode)
        }
        super.onCreate(savedInstanceState)
        // Re-apply after FlutterFragmentActivity switches from LaunchTheme to NormalTheme.
        applyWindowBackgroundColor(savedMode)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, THEME_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "setAppTheme") {
                    val mode = normalizeMode(call.argument<String>("mode"))
                    applyAndPersistThemeMode(mode)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            NOTIFICATIONS_LAUNCH_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == METHOD_CLEAR_LAUNCH_INTENT) {
                clearNotificationIntentIfNeeded()
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WINDOW_SECURITY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == METHOD_SET_SECURE_SCREEN) {
                val enabled = call.argument<Boolean>("enabled") ?: false
                applySecureScreenFlag(enabled)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEVICE_INFO_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == METHOD_GET_DEVICE_NAME) {
                result.success(resolveDeviceName())
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIA_PERMISSIONS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                METHOD_CHECK_LIVE_PERMISSIONS -> {
                    result.success(hasLiveSessionPermissions())
                }
                METHOD_REQUEST_LIVE_PERMISSIONS -> {
                    handleRequestLiveSessionPermissions(result)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasLiveSessionPermissions(): Boolean {
        val camGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA,
        ) == PackageManager.PERMISSION_GRANTED
        val micGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
        return camGranted && micGranted
    }

    private fun handleRequestLiveSessionPermissions(result: MethodChannel.Result) {
        if (hasLiveSessionPermissions()) {
            result.success(true)
            return
        }
        val missing = mutableListOf<String>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            missing.add(Manifest.permission.CAMERA)
        }
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            missing.add(Manifest.permission.RECORD_AUDIO)
        }
        pendingLivePermissionsResult?.success(false)
        pendingLivePermissionsResult = result
        ActivityCompat.requestPermissions(
            this,
            missing.toTypedArray(),
            LIVE_SESSION_PERMISSIONS_REQUEST_CODE,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == LIVE_SESSION_PERMISSIONS_REQUEST_CODE) {
            val pending = pendingLivePermissionsResult
            pendingLivePermissionsResult = null
            if (pending != null) {
                pending.success(hasLiveSessionPermissions())
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun resolveDeviceName(): String {
        val manufacturer = Build.MANUFACTURER?.trim().orEmpty()
        val model = Build.MODEL?.trim().orEmpty()
        if (manufacturer.isEmpty()) return model
        if (model.isEmpty()) return manufacturer
        if (model.lowercase().startsWith(manufacturer.lowercase())) return model
        return "$manufacturer $model"
    }

    private fun applySecureScreenFlag(enabled: Boolean) {
        if (enabled) {
            window?.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window?.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Intent.ACTION_MAIN) {
            setIntent(intent)
        }
    }

    private fun clearNotificationIntentIfNeeded() {
        val currentAction = intent?.action
        if (currentAction == ACTION_SELECT_NOTIFICATION ||
            currentAction == ACTION_SELECT_FOREGROUND_NOTIFICATION
        ) {
            setIntent(
                Intent(this, MainActivity::class.java).apply {
                    action = Intent.ACTION_MAIN
                    addCategory(Intent.CATEGORY_LAUNCHER)
                },
            )
        }
    }

    private fun normalizeMode(raw: String?): String = when (raw?.trim()?.lowercase()) {
        "light" -> MODE_LIGHT
        "oled", "dark" -> MODE_OLED
        "obsidian_plum", "obsidianplum" -> MODE_OBSIDIAN_PLUM
        "warm_espresso", "warmespresso" -> MODE_WARM_ESPRESSO
        "midnight_nordic", "midnightnordic" -> MODE_MIDNIGHT_NORDIC
        else -> MODE_SYSTEM
    }

    private fun isSystemNightMode(): Boolean {
        val nightMask = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        return nightMask == Configuration.UI_MODE_NIGHT_YES
    }

    private fun resolveBackgroundColor(mode: String): Int = when (mode) {
        MODE_LIGHT -> COLOR_LIGHT
        MODE_OLED -> COLOR_OLED
        MODE_OBSIDIAN_PLUM -> COLOR_OBSIDIAN_PLUM
        MODE_WARM_ESPRESSO -> COLOR_WARM_ESPRESSO
        MODE_MIDNIGHT_NORDIC -> COLOR_MIDNIGHT_NORDIC
        else -> if (isSystemNightMode()) COLOR_OLED else COLOR_LIGHT
    }

    private fun applyWindowBackgroundColor(mode: String) {
        window?.setBackgroundDrawable(ColorDrawable(resolveBackgroundColor(mode)))
    }

    private fun toNightMode(mode: String): Int = when (mode) {
        MODE_LIGHT -> UiModeManager.MODE_NIGHT_NO
        MODE_OLED,
        MODE_OBSIDIAN_PLUM,
        MODE_WARM_ESPRESSO,
        MODE_MIDNIGHT_NORDIC,
        -> UiModeManager.MODE_NIGHT_YES
        else -> UiModeManager.MODE_NIGHT_AUTO
    }

    private fun applyAndPersistThemeMode(mode: String) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val previousMode = prefs.getString(KEY_THEME_MODE, null)
        if (previousMode != mode) {
            prefs.edit().putString(KEY_THEME_MODE, mode).apply()
        }

        applyWindowBackgroundColor(mode)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val targetNightMode = toNightMode(mode)
            val previousNightMode = previousMode?.let { toNightMode(normalizeMode(it)) }
            if (previousNightMode != targetNightMode) {
                val uiModeManager = getSystemService(UiModeManager::class.java)
                uiModeManager?.setApplicationNightMode(targetNightMode)
            }
        }
    }
}
