package com.bangmujer.revapk.engine

import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipOutputStream

/**
 * ZIP read/write helpers used by [ApkEngine].
 *
 * Pure file work — no Android framework calls here.
 */
object ZipUtils {

    /** Lists every entry of a ZIP [file] as name/size/isDirectory maps. */
    fun listEntries(file: File): List<Map<String, Any>> {
        ZipFile(file).use { zip ->
            return zip.entries().toList().map { entry ->
                mapOf<String, Any>(
                    "name" to entry.name,
                    "size" to entry.size.coerceAtLeast(0),
                    "isDirectory" to entry.isDirectory,
                )
            }
        }
    }

    /**
     * Extracts [file] into [dest] (created if needed).
     * Returns the number of files extracted.
     */
    fun unzipTo(file: File, dest: File): Int {
        var count = 0
        ZipFile(file).use { zip ->
            for (entry in zip.entries()) {
                val out = File(dest, entry.name)
                if (entry.isDirectory) {
                    out.mkdirs()
                } else {
                    out.parentFile?.mkdirs()
                    zip.getInputStream(entry).use { input ->
                        FileOutputStream(out).use { output ->
                            input.copyTo(output)
                        }
                    }
                    count++
                }
            }
        }
        return count
    }

    /** Zips every file under [sourceDir] into [outputFile]. */
    fun zipDirectory(sourceDir: File, outputFile: File) {
        outputFile.parentFile?.mkdirs()
        ZipOutputStream(FileOutputStream(outputFile)).use { zip ->
            sourceDir.walkTopDown()
                .filter { it.isFile }
                .forEach { file ->
                    val relative = file.relativeTo(sourceDir).path
                        .replace(File.separatorChar, '/')
                    zip.putNextEntry(ZipEntry(relative))
                    FileInputStream(file).use { input ->
                        input.copyTo(zip)
                    }
                    zip.closeEntry()
                }
        }
    }
}
