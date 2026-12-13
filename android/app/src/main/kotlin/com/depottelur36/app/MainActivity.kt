package com.depottelur36.app

import android.os.Bundle
import android.view.animation.OvershootInterpolator
import android.widget.ImageView
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // 1. Inisialisasi Splash Screen — WAJIB sebelum super.onCreate()
        val splashScreen = installSplashScreen()

        super.onCreate(savedInstanceState)

        // 2. Animasi logo muncul membesar dengan efek memantul saat splash screen keluar
        splashScreen.setOnExitAnimationListener { splashScreenView ->
            val icon = try {
                splashScreenView.iconView
            } catch (_: Exception) {
                null
            }

            if (icon != null) {
                if (icon is ImageView) {
                    icon.setImageResource(R.mipmap.ic_launcher)
                }
                icon.scaleX = 0.1f
                icon.scaleY = 0.1f
                icon.animate()
                    .scaleX(1.0f)
                    .scaleY(1.0f)
                    .setDuration(500)
                    .setInterpolator(OvershootInterpolator(2.0f))
                    .withEndAction {
                        splashScreenView.remove()
                    }
                    .start()
            } else {
                splashScreenView.remove()
            }
        }
    }
}
