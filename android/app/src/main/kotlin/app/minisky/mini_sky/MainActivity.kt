package app.minisky.mini_sky

import android.content.Context
import android.net.wifi.WifiManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.game/lan_multicast"
        ).setMethodCallHandler { call, result ->
            val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            when (call.method) {
                "acquire" -> {
                    if (multicastLock == null) {
                        multicastLock = wifi.createMulticastLock("mini_sky_lan").apply {
                            setReferenceCounted(true)
                        }
                    }
                    try {
                        multicastLock?.acquire()
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "release" -> {
                    try {
                        multicastLock?.let { if (it.isHeld) it.release() }
                    } catch (_: Exception) {
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        try {
            multicastLock?.let { if (it.isHeld) it.release() }
        } catch (_: Exception) {
        }
        multicastLock = null
        super.onDestroy()
    }
}
