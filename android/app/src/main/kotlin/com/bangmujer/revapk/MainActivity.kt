package com.bangmujer.revapk

import com.bangmujer.revapk.engine.ApkEngine
import com.bangmujer.revapk.engine.InstalledExports
import com.bangmujer.revapk.engine.DeveloperWorkspace
import com.bangmujer.revapk.engine.LocalOcr
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File

/**
 * RevAPK native entry point (v0.1.0).
 *
 * Thin activity only: it registers the `revapk/engine` MethodChannel and
 * delegates every call to [ApkEngine]. All real work lives in
 * `engine/` (ApkEngine, ZipUtils, ManifestParser) — one file per
 * responsibility, ~300 lines max each.
 *
 * The developer workspace is separate from the legacy ZIP-only rebuild route.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "revapk/engine"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val engine = ApkEngine(applicationContext)
        val workspace=DeveloperWorkspace(applicationContext)
        val messenger=flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger,"revapk/ocr",StandardMethodCodec.INSTANCE,messenger.makeBackgroundTaskQueue())
            .setMethodCallHandler { call,result ->
                try {
                    if(call.method=="recognize") LocalOcr.recognize(call.argument<ByteArray>("bytes") ?: error("Image required"),result)
                    else result.notImplemented()
                }catch(e:Exception){result.error("OCR_FAILED",e.message,null)}
            }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
            StandardMethodCodec.INSTANCE,
            flutterEngine.dartExecutor.binaryMessenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            try {
                fun arg(key:String):String=call.argument<String>(key) ?: error("$key is required")
                when (call.method) {
                    "developerPrepare" -> result.success(workspace.prepare(arg("path"),arg("sha256"),arg("dex")))
                    "developerList" -> result.success(workspace.list())
                    "developerResume" -> result.success(workspace.resume(arg("id"),arg("sha256")))
                    "developerRead" -> result.success(workspace.read(arg("id"),arg("source")))
                    "developerRebuild" -> result.success(workspace.rebuild(arg("id"),arg("source"),arg("sha256"),arg("text")))
                    "developerSign" -> result.success(workspace.sign(arg("id"),arg("variant"),arg("keyPath"),arg("alias"),arg("password")))
                    "developerRemove" -> result.success(workspace.remove(arg("id")))
                    "listDebugApps" -> result.success(InstalledExports.list(applicationContext))
                    "exportDebugApp" -> {
                        val name = call.argument<String>("package")
                            ?: return@setMethodCallHandler result.error("NO_PACKAGE", "package required", null)
                        result.success(InstalledExports.export(applicationContext, name))
                    }
                    "listZipEntries" -> {
                        val path = call.argument<String>("path")
                            ?: return@setMethodCallHandler result.error(
                                "NO_PATH", "path is required", null,
                            )
                        result.success(engine.listZipEntries(File(path)))
                    }
                    "getApkInfo" -> {
                        val path = call.argument<String>("path")
                            ?: return@setMethodCallHandler result.error(
                                "NO_PATH", "path is required", null,
                            )
                        result.success(engine.getApkInfo(File(path)))
                    }
                    "unzipToCache" -> {
                        val path = call.argument<String>("path")
                            ?: return@setMethodCallHandler result.error(
                                "NO_PATH", "path is required", null,
                            )
                        result.success(engine.unzipToCache(File(path)))
                    }
                    "rezipApk" -> {
                        val sourceDir = call.argument<String>("sourceDir")
                            ?: return@setMethodCallHandler result.error(
                                "NO_DIR", "sourceDir is required", null,
                            )
                        val outputPath = call.argument<String>("outputPath")
                            ?: return@setMethodCallHandler result.error(
                                "NO_OUTPUT", "outputPath is required", null,
                            )
                        result.success(
                            engine.rezipApk(File(sourceDir), File(outputPath)),
                        )
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("ENGINE_ERROR", e.message, null)
            }
        }
    }
}
