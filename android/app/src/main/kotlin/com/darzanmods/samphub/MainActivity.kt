package com.darzanmods.samphub

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

private const val PICK_FILE = 4101

/** Pemilih file dan pemasang APK untuk lib/data/device.dart. */
class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var maxSize = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "samphub/files")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "pick" -> pick(call.argument<Number>("maxSize")!!.toLong(), result)
                        "updatesDir" -> result.success(File(cacheDir, "updates").path)
                        "install" -> result.success(install(File(call.argument<String>("path")!!)))
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
    }

    private fun pick(limit: Long, result: MethodChannel.Result) {
        if (pending != null) return result.success(null)
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
        startActivityForResult(intent, PICK_FILE)
        pending = result
        maxSize = limit
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_FILE) return super.onActivityResult(requestCode, resultCode, data)
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) return result.success(null)
        // File bisa besar atau berasal dari cloud, jadi disalin di luar thread UI.
        Thread {
            try {
                val file = copy(uri)
                runOnUiThread {
                    if (file == null) {
                        result.error("too_large", null, null)
                    } else {
                        result.success(mapOf("path" to file.path, "name" to file.name, "size" to file.length()))
                    }
                }
            } catch (e: Exception) {
                runOnUiThread { result.error("failed", e.message, null) }
            }
        }.start()
    }

    /** Menyalin file pilihan ke cache. Null jika melebihi batas ukuran. */
    private fun copy(uri: Uri): File? {
        val name = contentResolver
            .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?.substringAfterLast('/')
            ?.takeUnless { it.isBlank() || it == "." || it == ".." }
            ?: "file"
        val dir = File(cacheDir, "upload")
        dir.deleteRecursively()
        dir.mkdirs()
        val target = File(dir, name)
        var total = 0L
        contentResolver.openInputStream(uri)!!.use { input ->
            target.outputStream().use { output ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val read = input.read(buffer)
                    if (read < 0) break
                    total += read
                    if (total > maxSize) return null
                    output.write(buffer, 0, read)
                }
            }
        }
        return target
    }

    private fun install(apk: File): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
            startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")),
            )
            return false
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.files", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
        return true
    }
}
