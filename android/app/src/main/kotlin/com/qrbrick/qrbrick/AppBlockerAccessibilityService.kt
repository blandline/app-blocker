// android/app/src/main/kotlin/com/qrbrick/qrbrick/AppBlockerAccessibilityService.kt
// Fallback accessibility service for app detection.
// Only activate if UsageStats approach is unavailable.
// WARNING: Using as primary mechanism risks Play Store rejection.

package com.qrbrick.qrbrick

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.view.accessibility.AccessibilityEvent

class AppBlockerAccessibilityService : AccessibilityService() {

    private val overlayManager by lazy { OverlayManager(this) }
    private var currentOverlayVaultId: String? = null

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val packageName = event.packageName?.toString() ?: return
        if (packageName == this.packageName) return

        val prefs = getSharedPreferences("qrbrick_blocking", Context.MODE_PRIVATE)
        val allKeys = prefs.all.keys.filter { it.startsWith("blocked_") }

        for (key in allKeys) {
            val vaultId = key.removePrefix("blocked_")
            val isLocked = prefs.getBoolean("locked_$vaultId", false)
            if (!isLocked) continue

            val blockedPackages = prefs.getStringSet(key, emptySet()) ?: emptySet()
            if (blockedPackages.contains(packageName)) {
                if (currentOverlayVaultId != vaultId) {
                    currentOverlayVaultId = vaultId
                    overlayManager.showOverlay(vaultId = vaultId)
                }
                return
            }
        }

        // Package not blocked — hide overlay
        if (currentOverlayVaultId != null) {
            currentOverlayVaultId = null
            overlayManager.hideOverlay()
        }
    }

    override fun onInterrupt() {
        overlayManager.hideOverlay()
    }

    override fun onServiceConnected() {
        serviceInfo = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS
            notificationTimeout = 100
        }
    }
}
