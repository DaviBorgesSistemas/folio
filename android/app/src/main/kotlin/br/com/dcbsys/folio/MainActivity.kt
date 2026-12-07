package br.com.dcbsys.folio

import android.content.Intent
import android.media.MediaScannerConnection
import android.view.WindowManager
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// Subclasse própria para não colidir com os FileProvider das bibliotecas no manifest.
class FolioFileProvider : FileProvider()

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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "br.com.dcbsys.folio/open")
            .setMethodCallHandler { call, result ->
                val path = call.arguments as? String
                if (call.method != "open" || path == null) {
                    result.notImplemented()
                } else {
                    try {
                        openWith(File(path))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("open_failed", e.javaClass.simpleName, null)
                    }
                }
            }
    }

    private fun openWith(file: File) {
        val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
        val type = MimeTypeMap.getSingleton()
            .getMimeTypeFromExtension(file.extension.lowercase()) ?: "*/*"
        val view = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, type)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        startActivity(Intent.createChooser(view, "Abrir com"))
    }
}
