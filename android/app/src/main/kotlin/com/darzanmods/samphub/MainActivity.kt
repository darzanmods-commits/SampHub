package com.darzanmods.samphub

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.ImageDecoder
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

/** Pemilih file, pemasang APK, dan identitas perangkat untuk lib/data/device.dart. */
class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var maxSize = 0L
    private var pickingImage = false
    private val prefs by lazy { getSharedPreferences("samphub", MODE_PRIVATE) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "samphub/files")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "pick" -> pick(
                            call.argument<Number>("maxSize")!!.toLong(),
                            call.argument<Boolean>("image") == true,
                            result,
                        )
                        "device" -> result.success(device())
                        "read" -> result.success(prefs.getString(call.argument<String>("key"), null))
                        "write" -> {
                            prefs.edit()
                                .putString(call.argument<String>("key"), call.argument<String>("value"))
                                .apply()
                            result.success(null)
                        }
                        "updatesDir" -> result.success(File(cacheDir, "updates").path)
                        "install" -> result.success(install(File(call.argument<String>("path")!!)))
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
    }

    @SuppressLint("HardwareIds")
    private fun device(): Map<String, String>? {
        val id = Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: return null
        val model = if (Build.MODEL.startsWith(Build.MANUFACTURER, ignoreCase = true)) {
            Build.MODEL
        } else {
            "${Build.MANUFACTURER} ${Build.MODEL}"
        }
        return mapOf("id" to id, "model" to model)
    }

    private fun pick(limit: Long, image: Boolean, result: MethodChannel.Result) {
        if (pending != null) return result.success(null)
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(if (image) "image/*" else "*/*")
        startActivityForResult(intent, PICK_FILE)
        pending = result
        maxSize = limit
        pickingImage = image
    }

    /** Membarui intent agar tautan balik login Google (cold/warm start) terbaca. */
    override fun onNewIntent(intent: Intent) {
        setIntent(intent)
        super.onNewIntent(intent)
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
                val file = if (pickingImage) copyImage(uri) else copy(uri)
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

    /** Foto diperkecil ke JPEG maksimal 1280 piksel. Android lama menyalin apa adanya. */
    private fun copyImage(uri: Uri): File? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return copy(uri)
        val bitmap = ImageDecoder.decodeBitmap(ImageDecoder.createSource(contentResolver, uri)) { decoder, info, _ ->
            val longest = maxOf(info.size.width, info.size.height)
            if (longest > 1280) {
                decoder.setTargetSize(
                    maxOf(1, info.size.width * 1280 / longest),
                    maxOf(1, info.size.height * 1280 / longest),
                )
            }
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
        }
        val dir = File(cacheDir, "upload-image")
        dir.deleteRecursively()
        dir.mkdirs()
        val target = File(dir, "preview.jpg")
        target.outputStream().use { bitmap.compress(Bitmap.CompressFormat.JPEG, 85, it) }
        bitmap.recycle()
        return target.takeIf { it.length() <= maxSize }
    }

    /** Menyalin file pilihan ke cache. Null jika melebihi batas ukuran. */
    private fun copy(uri: Uri): File? {
        val name = contentResolver
            .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?.substringAfterLast('/')
            ?.takeUnless { it.isBlank() || it == "." || it == ".." }
            ?: "file"
        val dir = File(cacheDir, if (pickingImage) "upload-image" else "upload")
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
