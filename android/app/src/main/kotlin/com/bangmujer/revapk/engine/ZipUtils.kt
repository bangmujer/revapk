package com.bangmujer.revapk.engine

import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.CRC32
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
    private const val MAX_FILES = 30000
    private const val MAX_EXTRACTED_BYTES = 1024L * 1024L * 1024L

    fun unzipTo(file: File, dest: File): Int {
        require(dest.isDirectory && dest.list()?.isEmpty() == true) { "Destination must be empty" }
        val root = dest.canonicalFile
        val names = mutableSetOf<String>()
        var count = 0
        var total = 0L
        ZipFile(file).use { zip ->
            require(zip.size() <= MAX_FILES) { "Too many ZIP entries" }
            for (entry in zip.entries()) {
                require(entry.name.isNotEmpty() && !entry.name.startsWith("/") &&
                    !entry.name.contains('\\') && !entry.name.contains(':') &&
                    entry.name.split('/').none { it == ".." || it == "." }
                ) { "Unsafe ZIP entry" }
                val out = File(root, entry.name).canonicalFile
                require(out.path.startsWith(root.path + File.separator) && names.add(out.path)) {
                    "Unsafe or duplicate ZIP entry"
                }
                if (entry.isDirectory) {
                    require(out.mkdirs() || out.isDirectory) { "Cannot create directory" }
                } else {
                    require(entry.size >= 0 && entry.size <= MAX_EXTRACTED_BYTES - total) {
                        "ZIP size exceeds extraction limit"
                    }
                    out.parentFile?.mkdirs()
                    require(!out.exists()) { "ZIP path already exists" }
                    var written = 0L
                    val crc = CRC32()
                    zip.getInputStream(entry).use { input ->
                        FileOutputStream(out).use { output ->
                            val buffer = ByteArray(8192)
                            while (true) {
                                val read = input.read(buffer)
                                if (read < 0) break
                                written += read.toLong()
                                total += read.toLong()
                                require(written <= entry.size && total <= MAX_EXTRACTED_BYTES) {
                                    "ZIP entry exceeded declared size"
                                }
                                crc.update(buffer, 0, read)
                                output.write(buffer, 0, read)
                            }
                        }
                    }
                    require(written == entry.size && crc.value == entry.crc) { "ZIP integrity mismatch" }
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
