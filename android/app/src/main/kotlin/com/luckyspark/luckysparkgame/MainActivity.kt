package com.luckyspark.luckysparkgame

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Lucky Spark host activity.
 *
 * Bridges the WebView's <input type="file"> requests over a Method
 * Channel to the system chooser. Keeping this in pure Android avoids
 * pulling `file_picker` (whose Kotlin-only 10.x collides with Flutter's
 * built-in Kotlin support — see .cursor/rules/gray_part_pitfalls.md §1).
 *
 * The channel name must stay in sync with the Dart-side
 * `MethodChannel('luckyspark/native_pick')` used by
 * `lib/overlay/spark_portal.dart`.
 */
class MainActivity : FlutterActivity() {
    private val bridgeName = "luckyspark/native_pick"
    private val pickCode = 0x4C53
    private var awaiting: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, bridgeName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pick" -> {
                        val many = call.argument<Boolean>("multiple") ?: false
                        val types = call.argument<List<String>>("mimeTypes") ?: emptyList()
                        launchChooser(many, types, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun launchChooser(
        many: Boolean,
        mimeTypes: List<String>,
        result: MethodChannel.Result,
    ) {
        awaiting?.success(emptyList<String>())
        awaiting = result

        val cleanTypes = mimeTypes.filter { it.contains("/") }
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, many)
            when {
                cleanTypes.isEmpty() -> type = "*/*"
                cleanTypes.size == 1 -> type = cleanTypes[0]
                else -> {
                    type = "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, cleanTypes.toTypedArray())
                }
            }
        }

        try {
            startActivityForResult(Intent.createChooser(intent, null), pickCode)
        } catch (e: Exception) {
            awaiting = null
            result.success(emptyList<String>())
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickCode) return

        val out = awaiting
        awaiting = null
        if (out == null) return

        if (resultCode != Activity.RESULT_OK || data == null) {
            out.success(emptyList<String>())
            return
        }

        val gathered = ArrayList<String>()
        val clip = data.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) {
                gathered.add(clip.getItemAt(i).uri.toString())
            }
        } else {
            data.data?.let { gathered.add(it.toString()) }
        }
        out.success(gathered)
    }
}
