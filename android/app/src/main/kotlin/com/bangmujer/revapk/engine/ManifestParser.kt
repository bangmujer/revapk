package com.bangmujer.revapk.engine

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest

/** Package identity of an APK file, from PackageManager. */
data class PackageInfoData(
    val packageName: String?,
    val versionName: String?,
    val versionCode: Long?,
)

/**
 * Manifest / package parsing helpers used by [ApkEngine].
 *
 * Reads package info via `PackageManager.getPackageArchiveInfo` — the only
 * real manifest data available in v0.1.0. Full binary-AXML decoding of
 * AndroidManifest.xml is v0.2.0, so permissions / activities / services
 * are not readable yet and are labelled so in the UI.
 */
object ManifestParser {

    /**
     * Package info for [file], or null when PackageManager cannot parse it.
     * File facts (size, SHA-256) still stand when this returns null.
     */
    @Suppress("DEPRECATION")
    fun packageInfo(context: Context, file: File): PackageInfoData? {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                context.packageManager.getPackageArchiveInfo(file.absolutePath, 0)
            }
            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info?.longVersionCode
            } else {
                info?.versionCode?.toLong()
            }
            PackageInfoData(
                packageName = info?.packageName,
                versionName = info?.versionName,
                versionCode = versionCode,
            )
        } catch (_: Exception) {
            null
        }
    }

    /** Lower-case hex SHA-256 of a file's bytes. */
    fun sha256Of(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(8192)
            var read: Int
            while (input.read(buffer).also { read = it } != -1) {
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
