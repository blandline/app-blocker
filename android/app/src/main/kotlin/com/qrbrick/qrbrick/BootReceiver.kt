// android/app/src/main/kotlin/com/qrbrick/qrbrick/BootReceiver.kt
// Restarts the blocking service after device reboot.

package com.qrbrick.qrbrick

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return

        val isBoot = action == Intent.ACTION_BOOT_COMPLETED ||
                action == "android.intent.action.QUICKBOOT_POWERON" ||
                action == "com.htc.intent.action.QUICKBOOT_POWERON"

        if (!isBoot) return

        // Check if any vaults were locked before reboot
        val prefs = context.getSharedPreferences("qrbrick_blocking", Context.MODE_PRIVATE)
        val allKeys = prefs.all.keys
        val anyLocked = allKeys.any { key ->
            key.startsWith("locked_") && prefs.getBoolean(key, false)
        }

        if (anyLocked) {
            // Restart the blocking service — it will load all locked vaults from SharedPreferences
            val serviceIntent = Intent(context, BlockingService::class.java).apply {
                action = BlockingService.ACTION_START
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        }
    }
}
