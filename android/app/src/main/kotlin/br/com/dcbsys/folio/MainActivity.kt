package br.com.dcbsys.folio

import android.media.MediaScannerConnection
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "br.com.dcbsys.folio/secure")
            .setMethodCallHandler { call, result ->
                if (call.method == "setSecure") {
                    val enabled = call.arguments as? Boolean ?: false
                    runOnUiThread {
                        if (enabled) {
                            window.setFlags(
                                WindowManager.LayoutParams.FLAG_SECURE,
                                WindowManager.LayoutParams.FLAG_SECURE,
                            )
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "br.com.dcbsys.folio/media")
            .setMethodCallHandler { call, result ->
                if (call.method == "scan") {
                    val paths = (call.arguments as? List<*>)?.filterIsInstance<String>()
                    if (paths.isNullOrEmpty()) {
                        result.success(null)
                    } else {
                        // Para caminho que não existe mais, o scanner remove a linha do MediaStore.
                        MediaScannerConnection.scanFile(applicationContext, paths.toTypedArray(), null, null)
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
