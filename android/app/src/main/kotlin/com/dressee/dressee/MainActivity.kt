package com.dressee.dressee

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var backupPendingResult: MethodChannel.Result? = null
    private var pendingBackupContents: String? = null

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
            if (backupPendingResult != null) {
                result.error("busy", "A backup file operation is active", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "export" -> {
                    val contents = call.argument<String>("contents")
                    if (contents == null) {
                        result.error("invalid", "Backup contents are missing", null)
                        return@setMethodCallHandler
                    }
                    backupPendingResult = result
                    pendingBackupContents = contents
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, "dressee-backup.json")
                    }
                    startActivityForResult(intent, BACKUP_EXPORT_REQUEST)
                }
                "import" -> {
                    backupPendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                    }
                    startActivityForResult(intent, BACKUP_IMPORT_REQUEST)
                }
                else -> result.notImplemented()
            }
        }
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
            pendingBackupContents = null
            result.success(null)
            return
        }
        try {
            if (requestCode == BACKUP_EXPORT_REQUEST) {
                val contents = pendingBackupContents ?: ""
                pendingBackupContents = null
                contentResolver.openOutputStream(uri)?.bufferedWriter(Charsets.UTF_8)?.use {
                    it.write(contents)
                } ?: throw IllegalStateException("Cannot open destination")
                result.success(true)
            } else {
                val contents = contentResolver.openInputStream(uri)?.bufferedReader(Charsets.UTF_8)?.use {
                    it.readText()
                } ?: throw IllegalStateException("Cannot open selected file")
                result.success(contents)
            }
        } catch (error: Exception) {
            result.error("io", error.message ?: "Backup file operation failed", null)
        }
    }

    companion object {
        private const val BACKUP_EXPORT_REQUEST = 8291
        private const val BACKUP_IMPORT_REQUEST = 8292
    }
}
