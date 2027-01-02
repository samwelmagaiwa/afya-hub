package tz.healthcare.afya_hub

import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The screen stays on during a video visit, so that it does not lock in the middle of a consultation.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tz.healthcare.afya_hub/screen")
            .setMethodCallHandler { call, result ->
                val on = call.arguments as? Boolean
                if (call.method != "keepOn" || on == null) {
                    result.notImplemented()
                } else {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (on) window.addFlags(flag) else window.clearFlags(flag)
                    result.success(null)
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Health information must not appear in screenshots, screen recordings or the recent-apps preview.
        // Debug builds are left open so developers can take screenshots.
        val debuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (!debuggable) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
