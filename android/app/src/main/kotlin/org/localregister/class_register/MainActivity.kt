package org.localregister.class_register

import android.app.Activity
import android.content.Intent
import android.content.ClipData
import android.os.Bundle
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var output: String? = null
    private val exports get() = File(cacheDir, "register_exports")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        exports.listFiles()?.filter { System.currentTimeMillis() - it.lastModified() > 3600000L }?.forEach { it.delete() }
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "register/files").setMethodCallHandler { call, result ->
            if (pending != null) {
                result.error("busy", null, null)
                return@setMethodCallHandler
            }
            try {
                when (call.method) {
                    "directory" -> result.success(noBackupFilesDir.absolutePath)
                    "read" -> {
                        pending = result
                        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            type = "*/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }, 403)
                    }
                    "save", "share" -> {
                        val name = requireNotNull(call.argument<String>("name"))
                        require(name == File(name).name)
                        val content = requireNotNull(call.argument<String>("content"))
                        val mime = if (name.endsWith(".csv")) "text/csv" else "application/json"
                        if (call.method == "save") {
                            pending = result
                            output = content
                            startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                type = mime
                                addCategory(Intent.CATEGORY_OPENABLE)
                                putExtra(Intent.EXTRA_TITLE, name)
                            }, 402)
                        } else {
                            exports.mkdirs()
                            val file = File(exports, "${System.nanoTime()}_$name")
                            file.writeText(content)
                            val uri = FileProvider.getUriForFile(this, "$packageName.exports", file, name)
                            startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).apply {
                                type = mime
                                putExtra(Intent.EXTRA_STREAM, uri)
                                clipData = ClipData.newRawUri(name, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }, null))
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                pending = null
                output = null
                result.error("files", null, null)
            }
        }
    }
    @Deprecated("Document picker callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 402 && requestCode != 403) return
        val reply = pending ?: return
        pending = null
        val text = output
        output = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            reply.success(null)
            return
        }
        Thread {
            try {
                val value: Any = if (requestCode == 402) {
                    requireNotNull(contentResolver.openOutputStream(uri, "wt")).use {
                        it.write(requireNotNull(text).toByteArray())
                    }
                    true
                } else {
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        val bytes = ByteArrayOutputStream()
                        val buffer = ByteArray(8192)
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            require(bytes.size() + n <= 64 * 1024 * 1024)
                            bytes.write(buffer, 0, n)
                        }
                        bytes.toByteArray().decodeToString(throwOnInvalidSequence = true)
                    }
                }
                runOnUiThread { reply.success(value) }
            } catch (_: Exception) {
                runOnUiThread { reply.error("files", null, null) }
            }
        }.start()
    }
}
