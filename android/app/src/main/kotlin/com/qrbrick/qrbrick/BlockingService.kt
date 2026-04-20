// android/app/src/main/kotlin/com/qrbrick/qrbrick/BlockingService.kt
// Foreground service that polls UsageStats and shows the blocking overlay.

package com.qrbrick.qrbrick

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat

class BlockingService : Service() {

    companion object {
        const val ACTION_START = "com.qrbrick.START_BLOCKING"
        const val ACTION_STOP = "com.qrbrick.STOP_BLOCKING"
        const val ACTION_REMOVE_VAULT = "com.qrbrick.REMOVE_VAULT"
        const val EXTRA_VAULT_ID = "vault_id"
        const val EXTRA_PACKAGE_NAMES = "package_names"

        const val NOTIFICATION_ID = 1001
        const val CHANNEL_ID = "qrbrick_blocking"

        const val POLL_INTERVAL_MS = 1000L // 1 second

        @Volatile
        var isRunning = false
            private set
    }

    private val handler = Handler(Looper.getMainLooper())
    private val overlayManager by lazy { OverlayManager(this) }
    private val usageStatsManager by lazy {
        getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    }

    // Map of vaultId → set of blocked package names
    private val vaultBlockedPackages = mutableMapOf<String, MutableSet<String>>()
    private var currentOverlayVaultId: String? = null

    private val pollRunnable = object : Runnable {
        override fun run() {
            checkForegroundApp()
            handler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val vaultId = intent.getStringExtra(EXTRA_VAULT_ID) ?: return START_STICKY
                val packages = intent.getStringArrayListExtra(EXTRA_PACKAGE_NAMES) ?: ArrayList()
                vaultBlockedPackages[vaultId] = packages.toMutableSet()
                loadPersistedVaults()
                startForegroundWithNotification()
                startPolling()
                isRunning = true
            }
            ACTION_REMOVE_VAULT -> {
                val vaultId = intent.getStringExtra(EXTRA_VAULT_ID) ?: return START_STICKY
                vaultBlockedPackages.remove(vaultId)
                if (vaultBlockedPackages.isEmpty()) {
                    overlayManager.hideOverlay()
                    stopSelf()
                } else {
                    updateNotification()
                }
            }
            ACTION_STOP -> {
                overlayManager.hideOverlay()
                stopSelf()
            }
        }
        return START_STICKY
    }

    private fun loadPersistedVaults() {
        // Restore blocking state from SharedPreferences (survives service restart)
        val prefs = getSharedPreferences("qrbrick_blocking", Context.MODE_PRIVATE)
        val allKeys = prefs.all.keys.filter { it.startsWith("blocked_") }
        for (key in allKeys) {
            val vaultId = key.removePrefix("blocked_")
            if (prefs.getBoolean("locked_$vaultId", false)) {
                val packages = prefs.getStringSet(key, emptySet()) ?: emptySet()
                vaultBlockedPackages.getOrPut(vaultId) { mutableSetOf() }.addAll(packages)
            }
        }
    }

    private fun startPolling() {
        handler.removeCallbacks(pollRunnable)
        handler.post(pollRunnable)
    }

    private fun checkForegroundApp() {
        val now = System.currentTimeMillis()
        val events = usageStatsManager.queryEvents(now - 2000, now)
        val event = UsageEvents.Event()
        var latestForegroundPackage: String? = null

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                latestForegroundPackage = event.packageName
            }
        }

        if (latestForegroundPackage == null) return
        if (latestForegroundPackage == packageName) {
            // QRBrick is in foreground — hide overlay if showing
            overlayManager.hideOverlay()
            return
        }

        // Check if this package is in any locked vault
        val blockedByVaultId = vaultBlockedPackages.entries.firstOrNull { (_, packages) ->
            packages.contains(latestForegroundPackage)
        }?.key

        if (blockedByVaultId != null) {
            if (currentOverlayVaultId != blockedByVaultId) {
                currentOverlayVaultId = blockedByVaultId
                overlayManager.showOverlay(vaultId = blockedByVaultId)
            }
        } else {
            if (currentOverlayVaultId != null) {
                currentOverlayVaultId = null
                overlayManager.hideOverlay()
            }
        }
    }

    private fun startForegroundWithNotification() {
        val notification = buildNotification()
        startForeground(NOTIFICATION_ID, notification)
    }

    private fun updateNotification() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIFICATION_ID, buildNotification())
    }

    private fun buildNotification() = run {
        val blockedCount = vaultBlockedPackages.values.sumOf { it.size }
        val vaultCount = vaultBlockedPackages.size

        val tapIntent = Intent(this, MainActivity::class.java)
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val tapPending = PendingIntent.getActivity(this, 0, tapIntent, pendingFlags)

        NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("QRBrick is blocking apps")
            .setContentText("$vaultCount vault${if (vaultCount == 1) "" else "s"} • $blockedCount app${if (blockedCount == 1) "" else "s"} blocked")
            .setSmallIcon(android.R.drawable.ic_lock_lock) // Replace with app icon
            .setOngoing(true)
            .setContentIntent(tapPending)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "App Blocking",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shown while QRBrick is blocking apps"
                setShowBadge(false)
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacks(pollRunnable)
        overlayManager.hideOverlay()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
