package com.swipeclean.app

import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val storageChannel = "com.swipeclean.app/storage"
    private val deleteChannel = "com.swipeclean.app/media_delete"

    private val requestCodeDelete = 4101
    private val requestCodeTrash = 4102
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, storageChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceStorageInfo" -> {
                        try {
                            val stat = StatFs(Environment.getDataDirectory().path)
                            val totalBytes = stat.totalBytes
                            val freeBytes = stat.availableBytes
                            val usedBytes = (totalBytes - freeBytes).coerceAtLeast(0L)
                            result.success(
                                mapOf(
                                    "totalBytes" to totalBytes,
                                    "freeBytes" to freeBytes,
                                    "usedBytes" to usedBytes
                                )
                            )
                        } catch (e: Exception) {
                            result.error("STORAGE_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, deleteChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestDelete", "requestTrash" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "A deletion request is already active.", null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                            result.success("unsupported")
                            return@setMethodCallHandler
                        }
                        val items = call.argument<List<Map<String, Any>>>("items") ?: emptyList()
                        val uris = mutableListOf<Uri>()
                        for (item in items) {
                            val id = (item["id"] as? String)?.toLongOrNull() ?: continue
                            val isVideo = (item["isVideo"] as? Boolean) ?: false
                            val baseUri = if (isVideo) {
                                MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                            } else {
                                MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                            }
                            uris.add(ContentUris.withAppendedId(baseUri, id))
                        }

                        if (uris.isEmpty()) {
                            result.success("empty")
                            return@setMethodCallHandler
                        }

                        try {
                            pendingResult = result
                            val isTrash = call.method == "requestTrash"
                            val pi = if (isTrash) {
                                MediaStore.createTrashRequest(contentResolver, uris, true)
                            } else {
                                MediaStore.createDeleteRequest(contentResolver, uris)
                            }
                            startIntentSenderForResult(
                                pi.intentSender,
                                if (isTrash) requestCodeTrash else requestCodeDelete,
                                null,
                                0,
                                0,
                                0
                            )
                        } catch (e: Exception) {
                            pendingResult = null
                            result.error("DELETE_REQUEST_FAILED", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == requestCodeDelete || requestCode == requestCodeTrash) {
            val callback = pendingResult
            pendingResult = null
            if (resultCode == Activity.RESULT_OK) {
                callback?.success("approved")
            } else {
                callback?.success("cancelled")
            }
        }
    }
}
