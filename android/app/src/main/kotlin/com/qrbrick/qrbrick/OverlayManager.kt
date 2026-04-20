// android/app/src/main/kotlin/com/qrbrick/qrbrick/OverlayManager.kt
// Manages the SYSTEM_ALERT_WINDOW blocking overlay.
// Shows a full-screen overlay when a blocked app is in the foreground.

package com.qrbrick.qrbrick

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.TextView
import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.content.Intent

class OverlayManager(private val context: Context) {

    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var overlayView: View? = null

    fun showOverlay(vaultId: String) {
        if (overlayView != null) return // Already showing
        if (!canDrawOverlays()) return

        val view = createOverlayView(vaultId)
        overlayView = view

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_SYSTEM_ALERT
            },
            // NOT_FOCUSABLE: allows hardware back/home buttons to still work
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
        }

        try {
            windowManager.addView(view, params)
            animateIn(view)
        } catch (e: Exception) {
            overlayView = null
        }
    }

    fun hideOverlay() {
        val view = overlayView ?: return
        overlayView = null
        try {
            animateOut(view) {
                try {
                    windowManager.removeView(view)
                } catch (_: Exception) {}
            }
        } catch (_: Exception) {}
    }

    private fun createOverlayView(vaultId: String): View {
        // Programmatic view (no XML layout needed for minimal complexity)
        val rootLayout = android.widget.LinearLayout(context).apply {
            orientation = android.widget.LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#E6000000"))
            alpha = 0f
            layoutParams = android.widget.LinearLayout.LayoutParams(
                android.widget.LinearLayout.LayoutParams.MATCH_PARENT,
                android.widget.LinearLayout.LayoutParams.MATCH_PARENT
            )
        }

        // Lock icon
        val lockIcon = TextView(context).apply {
            text = "🔒"
            textSize = 64f
            gravity = Gravity.CENTER
            layoutParams = android.widget.LinearLayout.LayoutParams(
                android.widget.LinearLayout.LayoutParams.WRAP_CONTENT,
                android.widget.LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = 32 }
        }

        // Title
        val titleText = TextView(context).apply {
            text = "App Blocked"
            textSize = 28f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            typeface = android.graphics.Typeface.DEFAULT_BOLD
            layoutParams = android.widget.LinearLayout.LayoutParams(
                android.widget.LinearLayout.LayoutParams.WRAP_CONTENT,
                android.widget.LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = 16 }
        }

        // Subtitle
        val subtitleText = TextView(context).apply {
            text = "Scan your QR code to unlock"
            textSize = 16f
            setTextColor(Color.parseColor("#B0B8D0"))
            gravity = Gravity.CENTER
            layoutParams = android.widget.LinearLayout.LayoutParams(
                android.widget.LinearLayout.LayoutParams.WRAP_CONTENT,
                android.widget.LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = 48 }
        }

        // Open QRBrick button (brings app to foreground for scanning)
        val openButton = Button(context).apply {
            text = "Open QRBrick to Scan"
            setTextColor(Color.parseColor("#0A0E21"))
            setBackgroundColor(Color.parseColor("#00D4FF"))
            textSize = 16f
            layoutParams = android.widget.LinearLayout.LayoutParams(
                600, 120
            ).apply {
                gravity = Gravity.CENTER_HORIZONTAL
                bottomMargin = 16
            }
            setOnClickListener {
                // Launch QRBrick scanner
                val intent = context.packageManager.getLaunchIntentForPackage(context.packageName)
                intent?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (intent != null) context.startActivity(intent)
            }
        }

        // Branding
        val brandText = TextView(context).apply {
            text = "QRBrick"
            textSize = 13f
            setTextColor(Color.parseColor("#5C6B8A"))
            gravity = Gravity.CENTER
        }

        rootLayout.addView(lockIcon)
        rootLayout.addView(titleText)
        rootLayout.addView(subtitleText)
        rootLayout.addView(openButton)
        rootLayout.addView(brandText)

        return rootLayout
    }

    private fun animateIn(view: View) {
        val fadeIn = ObjectAnimator.ofFloat(view, "alpha", 0f, 1f).apply {
            duration = 300
        }
        val scaleX = ObjectAnimator.ofFloat(view, "scaleX", 0.95f, 1f).apply {
            duration = 300
        }
        val scaleY = ObjectAnimator.ofFloat(view, "scaleY", 0.95f, 1f).apply {
            duration = 300
        }
        AnimatorSet().apply {
            playTogether(fadeIn, scaleX, scaleY)
            start()
        }
    }

    private fun animateOut(view: View, onEnd: () -> Unit) {
        val fadeOut = ObjectAnimator.ofFloat(view, "alpha", 1f, 0f).apply {
            duration = 200
        }
        fadeOut.addListener(object : android.animation.AnimatorListenerAdapter() {
            override fun onAnimationEnd(animation: android.animation.Animator) {
                onEnd()
            }
        })
        fadeOut.start()
    }

    private fun canDrawOverlays(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }
}
