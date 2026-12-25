package com.dressee.dressee

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream

class MainActivity : FlutterActivity() {
    private var backupPendingResult: MethodChannel.Result? = null
    private var backupOutputStream: OutputStream? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dressee/share",
        ).setMethodCallHandler { call, result ->
            if (call.method != "share") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val title = call.argument<String>("title") ?: ""
            val text = call.argument<String>("text") ?: ""
            val url = call.argument<String>("url") ?: ""
            val body = when {
                url.isBlank() || text.contains(url) -> text
                text.isBlank() -> url
                else -> "$text\n$url"
            }
            try {
                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_SUBJECT, title)
                    putExtra(Intent.EXTRA_TEXT, body)
                }
                startActivity(Intent.createChooser(send, title))
                result.success(true)
            } catch (_: ActivityNotFoundException) {
                result.success(false)
            } catch (_: Exception) {
                result.success(false)
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dressee/backup_files",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "export" -> {
                    if (backupPendingResult != null || backupOutputStream != null) {
                        result.error("busy", "A backup file operation is active", null)
                        return@setMethodCallHandler
                    }
                    backupPendingResult = result
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/zip"
                        putExtra(Intent.EXTRA_TITLE, "dressee-backup.zip")
                    }
                    startActivityForResult(intent, BACKUP_EXPORT_REQUEST)
                }
                "writeChunk" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val stream = backupOutputStream
                    if (bytes == null || stream == null) {
                        result.error("invalid", "No active backup export", null)
                        return@setMethodCallHandler
                    }
                    try {
                        stream.write(bytes)
                        result.success(null)
                    } catch (error: Exception) {
                        closeOutputStream()
                        result.error("io", error.message ?: "Backup write failed", null)
                    }
                }
                "finishExport" -> {
                    val stream = backupOutputStream
                    if (stream == null) {
                        result.error("invalid", "No active backup export", null)
                        return@setMethodCallHandler
                    }
                    backupOutputStream = null
                    try {
                        stream.close()
                        result.success(true)
                    } catch (error: Exception) {
                        result.error("io", error.message ?: "Backup close failed", null)
                    }
                }
                "abortExport" -> {
                    closeOutputStream()
                    result.success(null)
                }
                "import" -> {
                    if (backupPendingResult != null || backupOutputStream != null) {
                        result.error("busy", "A backup file operation is active", null)
                        return@setMethodCallHandler
                    }
                    backupPendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf("application/zip", "application/json"),
                        )
                    }
                    startActivityForResult(intent, BACKUP_IMPORT_REQUEST)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun closeOutputStream() {
        val stream = backupOutputStream
        backupOutputStream = null
        try {
            stream?.close()
        } catch (_: Exception) {
            // Nothing else to clean up.
        }
    }

    override fun onDestroy() {
        closeOutputStream()
        super.onDestroy()
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != BACKUP_EXPORT_REQUEST && requestCode != BACKUP_IMPORT_REQUEST) {
            return
        }
        val result = backupPendingResult ?: return
        backupPendingResult = null
        val uri: Uri? = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(if (requestCode == BACKUP_EXPORT_REQUEST) false else null)
            return
        }
        try {
            if (requestCode == BACKUP_EXPORT_REQUEST) {
                val stream = contentResolver.openOutputStream(uri)
                    ?: throw IllegalStateException("Cannot open destination")
                backupOutputStream = stream
                result.success(true)
            } else {
                val contents = contentResolver.openInputStream(uri)?.use {
                    it.readBytes()
                } ?: throw IllegalStateException("Cannot open selected file")
                result.success(contents)
            }
        } catch (error: Exception) {
            closeOutputStream()
            result.error("io", error.message ?: "Backup file operation failed", null)
        }
    }

    companion object {
        private const val BACKUP_EXPORT_REQUEST = 8291
        private const val BACKUP_IMPORT_REQUEST = 8292
    }
}
