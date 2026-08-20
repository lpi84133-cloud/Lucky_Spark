package com.luckyspark.luckysparkgame.host

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Lucky Spark host activity.
 *
 * Bridges the WebView's <input type="file"> requests over a Method
 * Channel to the Android system file chooser. Keeping this in native
 * Kotlin avoids the `file_picker` plugin dependency, whose 10.x branch
 * conflicts with the Kotlin stdlib bundled by Flutter's Android runtime.
 *
 * Channel + method names MUST match the Dart-side
 * `MethodChannel('ls.spark.upload/v2').invokeMethod('open', …)` in
 * `lib/panels/live_event_stage.dart`.
 */
class LuckySparkHost : FlutterActivity() {

    private val portChannel = "ls.spark.upload/v2"
    private val kPickRequest = 0x4C53  // 'LS' in hex — unique request code

    private var dartCallback: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, portChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val many = call.argument<Boolean>("allowMany") ?: false
                val filters = call.argument<List<String>>("filters") ?: emptyList()
                openDrawer(many, filters, result)
            }
    }

    private fun openDrawer(
        allowMany: Boolean,
        filters: List<String>,
        result: MethodChannel.Result,
    ) {
        // Resolve any stale pending request before starting a new one.
        dartCallback?.success(emptyList<String>())
        dartCallback = result

        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, allowMany)
            val cleaned = filters.filter { it.contains("/") }
            when {
                cleaned.isEmpty() -> type = "*/*"
                cleaned.size == 1 -> type = cleaned[0]
                else -> {
                    type = "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, cleaned.toTypedArray())
                }
            }
        }

        try {
            startActivityForResult(Intent.createChooser(intent, null), kPickRequest)
        } catch (e: Exception) {
            dartCallback = null
            result.success(emptyList<String>())
        }
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == kPickRequest) {
            val out = dartCallback
            dartCallback = null

            if (out == null) {
                super.onActivityResult(requestCode, resultCode, data)
                return
            }

            if (resultCode != Activity.RESULT_OK || data == null) {
                out.success(emptyList<String>())
                return
            }

            val uris = mutableListOf<String>()
            val clip = data.clipData
            if (clip != null) {
                for (i in 0 until clip.itemCount) {
                    uris.add(clip.getItemAt(i).uri.toString())
                }
            } else {
                data.data?.toString()?.let { uris.add(it) }
            }
            out.success(uris)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
