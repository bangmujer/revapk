package com.bangmujer.revapk.engine

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.UUID

/** Export only visible, debuggable developer packages; no app-data access. */
object InstalledExports {
    private const val MAX_BYTES = 512L * 1024 * 1024
    private val packagePattern = Regex("^[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*)+$")

    @Suppress("DEPRECATION")
    fun list(context: Context): List<Map<String, String>> {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(launcher, 0)
            .mapNotNull { it.activityInfo?.applicationInfo }
            .filter { (it.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0 }
            .distinctBy { it.packageName }
            .sortedBy { it.packageName }
            .take(250)
            .map { mapOf("package" to it.packageName, "label" to it.loadLabel(pm).toString()) }
    }

    @Suppress("DEPRECATION")
    fun export(context: Context, packageName: String): List<Map<String, String>> {
        require(packagePattern.matches(packageName)) { "Invalid package name" }
        require(list(context).any { it["package"] == packageName }) { "Not a visible developer debug app" }
        val info = context.packageManager.getApplicationInfo(packageName, 0)
        require((info.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) { "Debug app required" }
        val sources = listOf(info.sourceDir) + (info.splitSourceDirs?.toList() ?: emptyList())
        require(sources.size <= 64 && sources.distinct().size == sources.size) { "Unsupported APK set" }
        val files = sources.map { File(it) }
        require(files.all { it.isFile && it.length() > 0 && it.length() <= MAX_BYTES }) { "APK unavailable" }
        require(files.sumOf { it.length() } <= MAX_BYTES) { "APK set exceeds size limit" }
        val parent = File(context.filesDir, "revapk/installed")
        require(parent.mkdirs() || parent.isDirectory)
        val dest = File(parent, UUID.randomUUID().toString())
        require(dest.mkdir())
        try {
            var total = 0L
            val records = files.mapIndexed { index, source ->
                val size = source.length()
                val expected = ManifestParser.sha256Of(source)
                val output = File(dest, if (index == 0) "base.apk" else "split-${index}.apk")
                require(output.createNewFile())
                var copied = 0L
                FileInputStream(source).use { input ->
                    FileOutputStream(output).use { stream ->
                        val buffer = ByteArray(8192)
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            total += n
                            copied += n
                            require(total <= MAX_BYTES && copied <= size) { "APK changed during copy" }
                            stream.write(buffer, 0, n)
                        }
                    }
                }
                require(copied == size && ManifestParser.sha256Of(output) == expected) { "APK copy hash mismatch" }
                mapOf("path" to output.absolutePath, "name" to source.name, "sha256" to expected)
            }
            // Refuse export if the installed package changed during the operation.
            val current = context.packageManager.getApplicationInfo(packageName, 0)
            val currentSources = listOf(current.sourceDir) + (current.splitSourceDirs?.toList() ?: emptyList())
            require(currentSources == sources) { "Installed app updated during export" }
            return records
        } catch (error: Exception) {
            dest.deleteRecursively()
            throw error
        }
    }
}
