package com.bangmujer.revapk.engine

import android.content.Context
import java.io.File

/**
 * RevAPK native engine (v0.1.0) — real implementations, not stubs.
 *
 * - [listZipEntries]: enumerate ZIP entries of an APK.
 * - [getApkInfo]: file facts + PackageManager info via [ManifestParser].
 * - [unzipToCache]: extract the APK into the app cache dir.
 * - [rezipApk]: re-zip an extracted directory back into an APK file.
 *
 * ZIP read/write lives in [ZipUtils]; package parsing in [ManifestParser].
 * Honest limits: ZIP-level work only. Full apktool / baksmali / smali
 * patching and apksig signing are v0.2.0.
 */
class ApkEngine(private val context: Context) {

    /** Lists every ZIP entry of [file] as name/size/isDirectory maps. */
    fun listZipEntries(file: File): List<Map<String, Any>> =
        ZipUtils.listEntries(file)

    /** File facts (size, SHA-256) + package info for [file]. */
    fun getApkInfo(file: File): Map<String, Any?> {
        val packageInfo = ManifestParser.packageInfo(context, file)
        return mapOf<String, Any?>(
            "path" to file.absolutePath,
            "fileName" to file.name,
            "size" to file.length(),
            "sha256" to ManifestParser.sha256Of(file),
            "packageName" to packageInfo?.packageName,
            "versionName" to packageInfo?.versionName,
            "versionCode" to packageInfo?.versionCode,
        )
    }

    /** Extracts [file] into the app cache dir; returns the extracted dir. */
    fun unzipToCache(file: File): String {
        val parent = File(context.cacheDir, "revapk/extracted")
        require(parent.mkdirs() || parent.isDirectory) { "Cannot create extraction folder" }
        val dest = File(parent, java.util.UUID.randomUUID().toString())
        require(dest.mkdir()) { "Cannot create extraction workspace" }
        try {
            val count = ZipUtils.unzipTo(file, dest)
            require(count > 0) { "APK kosong / tidak ada entri" }
            return dest.absolutePath
        } catch (e: Exception) {
            dest.deleteRecursively()
            throw e
        }
    }

    /** Re-zips [sourceDir] into [outputFile]; returns the output path. */
    fun rezipApk(sourceDir: File, outputFile: File): String {
        ZipUtils.zipDirectory(sourceDir, outputFile)
        return outputFile.absolutePath
    }
}
