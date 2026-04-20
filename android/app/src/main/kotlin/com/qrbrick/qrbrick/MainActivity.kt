// android/app/src/main/kotlin/com/qrbrick/qrbrick/MainActivity.kt
// Main Android activity — sets up the Flutter MethodChannel for blocking.

package com.qrbrick.qrbrick

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.util.Base64

class MainActivity : FlutterActivity() {

    private val channelName = "com.qrbrick/blocking"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                // ─── Permissions ──────────────────────────────────────────

                "requestUsageStatsPermission" -> {
                    val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    startActivity(intent)
                    result.success(null)
                }

                "requestOverlayPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        startActivity(intent)
                    }
                    result.success(null)
                }

                "hasUsageStatsPermission" -> {
                    result.success(hasUsageStatsPermission())
                }

                "hasOverlayPermission" -> {
                    result.success(
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                    )
                }

                // ─── App List ─────────────────────────────────────────────

                "getInstalledApps" -> {
                    val includeSystem = call.argument<Boolean>("includeSystem") ?: false
                    Thread {
                        val apps = InstalledAppsHelper.getInstalledApps(this, includeSystem)
                        runOnUiThread { result.success(apps) }
                    }.start()
                }

                // ─── Blocking ─────────────────────────────────────────────

                "applyBlocking" -> {
                    val vaultId = call.argument<String>("vaultId") ?: run {
                        result.error("INVALID_ARGS", "vaultId required", null)
                        return@setMethodCallHandler
                    }
                    val packageNames = call.argument<List<String>>("packageNames") ?: emptyList()

                    // Save to SharedPreferences (survives service restart)
                    val prefs = getSharedPreferences("qrbrick_blocking", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putStringSet("blocked_${vaultId}", packageNames.toSet())
                        .putBoolean("locked_${vaultId}", true)
                        .apply()

                    // Start/update foreground service
                    val intent = Intent(this, BlockingService::class.java).apply {
                        action = BlockingService.ACTION_START
                        putExtra(BlockingService.EXTRA_VAULT_ID, vaultId)
                        putStringArrayListExtra(
                            BlockingService.EXTRA_PACKAGE_NAMES,
                            ArrayList(packageNames)
                        )
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }

                "removeBlocking" -> {
                    val vaultId = call.argument<String>("vaultId") ?: run {
                        result.error("INVALID_ARGS", "vaultId required", null)
                        return@setMethodCallHandler
                    }

                    val prefs = getSharedPreferences("qrbrick_blocking", Context.MODE_PRIVATE)
                    prefs.edit()
                        .remove("blocked_${vaultId}")
                        .putBoolean("locked_${vaultId}", false)
                        .apply()

                    val intent = Intent(this, BlockingService::class.java).apply {
                        action = BlockingService.ACTION_REMOVE_VAULT
                        putExtra(BlockingService.EXTRA_VAULT_ID, vaultId)
                    }
                    startService(intent)
                    result.success(true)
                }

                "removeAllBlocking" -> {
                    val intent = Intent(this, BlockingService::class.java).apply {
                        action = BlockingService.ACTION_STOP
                    }
                    startService(intent)

                    val prefs = getSharedPreferences("qrbrick_blocking", Context.MODE_PRIVATE)
                    val allKeys = prefs.all.keys.toList()
                    prefs.edit().also { edit ->
                        allKeys.forEach { edit.remove(it) }
                    }.apply()

                    result.success(true)
                }

                "isBlockingActive" -> {
                    result.success(BlockingService.isRunning)
                }

                // ─── Platform Capabilities ────────────────────────────────

                "getPlatformCapabilities" -> {
                    result.success(mapOf(
                        "hasScreenTime" to false,
                        "hasUsageStats" to hasUsageStatsPermission(),
                        "hasOverlay" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                    ))
                }

                // ─── Not Implemented ──────────────────────────────────────

                "requestScreenTimeAuth",
                "isScreenTimeAuthorized",
                "openAppPicker",
                "getSelectionInfo" -> {
                    // iOS-only methods — not applicable on Android
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }
}

// ─── Installed Apps Helper ────────────────────────────────────────────────

object InstalledAppsHelper {
    fun getInstalledApps(
        context: Context,
        includeSystem: Boolean
    ): List<Map<String, Any?>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val launchableApps = pm.queryIntentActivities(intent, 0)
            .map { it.activityInfo.packageName }
            .toSet()

        return pm.getInstalledApplications(0)
            .filter { app ->
                val isSystem = (app.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0
                if (!includeSystem && isSystem) return@filter false
                if (!includeSystem && !launchableApps.contains(app.packageName)) return@filter false
                app.packageName != context.packageName // exclude self
            }
            .map { app ->
                val label = pm.getApplicationLabel(app).toString()
                val icon: String? = try {
                    val drawable: Drawable = pm.getApplicationIcon(app.packageName)
                    val bitmap = drawableToBitmap(drawable)
                    val stream = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 80, stream)
                    Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
                } catch (e: Exception) {
                    null
                }

                mapOf(
                    "packageName" to app.packageName,
                    "label" to label,
                    "iconBase64" to icon,
                    "isSystemApp" to ((app.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0)
                )
            }
            .sortedBy { it["label"] as? String ?: "" }
    }

    private fun drawableToBitmap(drawable: Drawable): Bitmap {
        val bitmap = Bitmap.createBitmap(
            drawable.intrinsicWidth.coerceAtLeast(1),
            drawable.intrinsicHeight.coerceAtLeast(1),
            Bitmap.Config.ARGB_8888
        )
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return bitmap
    }
}
