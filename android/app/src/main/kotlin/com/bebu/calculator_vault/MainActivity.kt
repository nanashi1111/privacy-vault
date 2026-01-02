package com.bebu.calculator_vault

import android.content.ComponentName
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.bebu.media_channel"
    private val ICON_CHANNEL = "com.calculator.vault/icon"

    // All activity-alias names that correspond to launcher icons.
    // The first one ("calculator") maps to the default MainActivity launcher.
    private val iconAliases = listOf(
        "calculator", "calc_blue", "calc_orange", "calc_purple", "calc_red", "calc_green", "calc_amber", "calc_slate"
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── Icon switching channel ────────────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ICON_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setIcon" -> {
                        val iconId = call.argument<String>("iconId") ?: "calculator"
                        try {
                            setLauncherIcon(iconId)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ICON_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ── Media channel ─────────────────────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getMediaFiles" -> {
                        val type = call.argument<String>("type") ?: "all"
                        try {
                            val files = getMediaFiles(type)
                            result.success(files)
                        } catch (e: Exception) {
                            result.error("QUERY_ERROR", e.message, null)
                        }
                    }
                    "deleteFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        val success = deleteFileFromDevice(path)
                        result.success(success)
                    }
                    "scanFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        scanFileIntoMediaStore(path) { success ->
                            result.success(success)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getMediaFiles(type: String): List<Map<String, Any>> {
        val files = mutableListOf<Map<String, Any>>()

        val collections = when (type) {
            "images" -> listOf(MediaStore.Images.Media.EXTERNAL_CONTENT_URI)
            "videos" -> listOf(MediaStore.Video.Media.EXTERNAL_CONTENT_URI)
            "audio" -> listOf(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI)
            else -> listOf(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            )
        }

        @Suppress("DEPRECATION")
        val projection = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.DATA,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_MODIFIED,
            MediaStore.MediaColumns.MIME_TYPE
        )

        for (collection in collections) {
            val cursor = contentResolver.query(
                collection,
                projection,
                null,
                null,
                "${MediaStore.MediaColumns.DATE_MODIFIED} DESC"
            )

            cursor?.use {
                val idCol = it.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                val nameCol = it.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
                @Suppress("DEPRECATION")
                val pathCol = it.getColumnIndexOrThrow(MediaStore.MediaColumns.DATA)
                val sizeCol = it.getColumnIndexOrThrow(MediaStore.MediaColumns.SIZE)
                val dateCol = it.getColumnIndexOrThrow(MediaStore.MediaColumns.DATE_MODIFIED)
                val mimeCol = it.getColumnIndexOrThrow(MediaStore.MediaColumns.MIME_TYPE)

                while (it.moveToNext()) {
                    val id = it.getLong(idCol)
                    val name = it.getString(nameCol) ?: "Unknown"
                    val path = it.getString(pathCol) ?: ""
                    val size = it.getLong(sizeCol)
                    val date = it.getLong(dateCol)
                    val mime = it.getString(mimeCol) ?: ""

                    if (path.isEmpty()) continue

                    val mediaType = when {
                        mime.startsWith("image") -> "image"
                        mime.startsWith("video") -> "video"
                        mime.startsWith("audio") -> "audio"
                        else -> "other"
                    }

                    files.add(
                        mapOf(
                            "id" to id,
                            "name" to name,
                            "path" to path,
                            "size" to size,
                            "date" to date,
                            "mimeType" to mime,
                            "mediaType" to mediaType
                        )
                    )
                }
            }
        }

        files.sortByDescending { it["date"] as Long }
        return files
    }

    @Suppress("DEPRECATION")
    private fun deleteFileFromDevice(path: String): Boolean {
        return try {
            val collections = listOf(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            )

            for (collection in collections) {
                val rowsDeleted = contentResolver.delete(
                    collection,
                    "${MediaStore.MediaColumns.DATA} = ?",
                    arrayOf(path)
                )
                if (rowsDeleted > 0) break
            }

            val file = java.io.File(path)
            if (file.exists()) {
                file.delete()
            }

            true
        } catch (e: Exception) {
            e.printStackTrace()
            try {
                val file = java.io.File(path)
                if (file.exists()) file.delete() else true
            } catch (_: Exception) {
                false
            }
        }
    }

    /// Scan a file so it appears in the device gallery / file manager.
    private fun scanFileIntoMediaStore(path: String, callback: (Boolean) -> Unit) {
        try {
            val file = java.io.File(path)
            if (!file.exists()) {
                callback(false)
                return
            }

            val ext = MimeTypeMap.getFileExtensionFromUrl(path) ?: file.extension
            val mimeType = MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: "application/octet-stream"

            // On Android 10+, insert into MediaStore for immediate visibility
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val collection = when {
                    mimeType.startsWith("image") -> MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    mimeType.startsWith("video") -> MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    mimeType.startsWith("audio") -> MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    else -> MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                }

                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
                    put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                    put(MediaStore.MediaColumns.SIZE, file.length())
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                    @Suppress("DEPRECATION")
                    put(MediaStore.MediaColumns.DATA, file.absolutePath)
                }

                try {
                    contentResolver.insert(collection, values)
                } catch (_: Exception) {
                    // Row may already exist; fall through to scanner
                }
            }

            // Also trigger the legacy media scanner for broad compatibility
            MediaScannerConnection.scanFile(
                this,
                arrayOf(path),
                arrayOf(mimeType)
            ) { _, _ ->
                callback(true)
            }
        } catch (e: Exception) {
            e.printStackTrace()
            callback(false)
        }
    }

    /// Enable the activity-alias matching [iconId] and disable all others.
    /// "calculator" (default) uses MainActivity's own launcher entry — we never
    /// disable MainActivity itself because that breaks ADB launch & debug.
    private fun setLauncherIcon(iconId: String) {
        val pm = packageManager
        val pkg = packageName

        // When selecting the default "calculator" icon, enable MainActivity
        // and disable all aliases. When selecting an alias icon, we still keep
        // MainActivity enabled (it has no LAUNCHER filter when an alias is active
        // because the alias overrides it) — but we never disable the component.
        for (alias in iconAliases) {
            if (alias == "calculator") {
                // Never disable MainActivity — just ensure it's in default state
                val mainComponent = ComponentName(pkg, "$pkg.MainActivity")
                val mainState = if (iconId == "calculator") {
                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                } else {
                    // Keep it enabled (default) so ADB/debug launch still works.
                    // The alias with LAUNCHER filter will take priority on the home screen.
                    PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
                }
                pm.setComponentEnabledSetting(
                    mainComponent,
                    mainState,
                    PackageManager.DONT_KILL_APP
                )
            } else {
                val component = ComponentName(pkg, "$pkg.Icon_$alias")
                val newState = if (alias == iconId) {
                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                } else {
                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                }
                pm.setComponentEnabledSetting(
                    component,
                    newState,
                    PackageManager.DONT_KILL_APP
                )
            }
        }
    }
}
