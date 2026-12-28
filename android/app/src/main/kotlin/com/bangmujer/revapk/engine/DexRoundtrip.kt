package com.bangmujer.revapk.engine

import com.android.tools.smali.baksmali.Baksmali
import com.android.tools.smali.baksmali.BaksmaliOptions
import com.android.tools.smali.dexlib2.DexFileFactory
import com.android.tools.smali.smali.Smali
import com.android.tools.smali.smali.SmaliOptions
import java.io.File
import java.util.zip.CRC32
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipOutputStream

/** Bounded DEX tooling for a developer's explicitly selected debug APK.
 * Compiles Smali only: no class loading, instrumentation or automatic patches.
 */
object DexRoundtrip {
    const val MAX_DEX = 8L * 1024 * 1024
    const val MAX_SOURCE = 64L * 1024 * 1024
    const val MAX_CLASSES = 2500
    const val MAX_APK = 128L * 1024 * 1024
    const val MAX_EXPANDED = 384L * 1024 * 1024
    val dexName = Regex("^classes(?:[2-9]|[1-9][0-9]+)?\\.dex$")

    fun extractDex(apk: File, name: String, out: File) {
        require(dexName.matches(name) && !out.exists() && apk.length() in 1..MAX_APK)
        ZipFile(apk).use { zip ->
            require(zip.size() <= 30000)
            val hits=zip.entries().toList().filter { it.name==name }
            require(hits.size==1) { "DEX missing or ambiguous" }
            val entry=hits.single()
            require(!entry.isDirectory && entry.size in 112..MAX_DEX)
            out.outputStream().use { output ->
                copyChecked(zip,entry,MAX_DEX) { bytes, n -> output.write(bytes,0,n) }
            }
        }
        require(out.inputStream().use { val magic=ByteArray(4); it.read(magic)==4 && magic.contentEquals(byteArrayOf(100,101,120,10)) }) {
            "Only ordinary DEX supported"
        }
    }

    fun disassemble(dex: File, destination: File): Int {
        require(dex.length() in 112..MAX_DEX && !destination.exists())
        val parsed=DexFileFactory.loadDexFile(dex,null)
        require(parsed.classes.size in 1..MAX_CLASSES) { "DEX class count exceeds mobile limit" }
        // Only ordinary, bounded Java-style class paths are accepted on mobile.
        val descriptor=Regex("^L[A-Za-z0-9_$]+(?:/[A-Za-z0-9_$]+)*;$")
        require(parsed.classes.all { it.type.length<=250 && descriptor.matches(it.type) }) {
            "Unsupported class name for bounded mobile workspace"
        }
        require(destination.mkdir())
        val options=BaksmaliOptions()
        options.apiLevel=parsed.opcodes.api
        require(Baksmali.disassembleDexFile(parsed,destination,1,options)) { "DEX disassembly failed" }
        sourceFiles(destination)
        return options.apiLevel
    }

    fun sourceFiles(root: File): List<File> {
        val files=mutableListOf<File>()
        var bytes=0L
        var nodes=0
        root.walkTopDown().forEach { file ->
            require(++nodes<=MAX_CLASSES*4 && (file.canonicalPath.startsWith(root.canonicalPath+File.separator) ||
                file.canonicalFile==root.canonicalFile)) { "Source tree exceeds limit" }
            require(file.absoluteFile==file.canonicalFile) { "Symbolic source path rejected" }
            if(file.isFile) {
                require(file.name.endsWith(".smali")) { "Unexpected source file" }
                bytes+=file.length()
                require(bytes<=MAX_SOURCE && files.size<MAX_CLASSES)
                files.add(file)
            }
        }
        require(files.isNotEmpty())
        return files.sortedBy { it.relativeTo(root).invariantSeparatorsPath }
    }

    fun assemble(root: File, output: File, api: Int, originalDex: File?=null) {
        require(api in 1..100 && !output.exists())
        val sources=sourceFiles(root)
        val options=SmaliOptions().apply {
            apiLevel=api
            jobs=1
            outputDexFile=output.path
        }
        require(Smali.assemble(options,sources.map { it.path })) { "Smali assembly failed" }
        require(output.length() in 112..MAX_DEX) { "Rebuilt DEX exceeds mobile limit" }
        val parsed=DexFileFactory.loadDexFile(output,null)
        if(originalDex!=null) {
            val before=DexFileFactory.loadDexFile(originalDex,null).classes.map { it.type }.toSet()
            require(parsed.classes.map { it.type }.toSet()==before) { "Class set changed; use desktop project tooling" }
        }
        require(parsed.classes.size in 1..MAX_CLASSES)
    }

    private fun safeEntry(name: String): Boolean =
        name.isNotBlank() && !name.startsWith("/") && !name.contains('\\') &&
        !name.contains(':') && !name.contains('\u0000') &&
        name.split('/').none { it==".." || it=="." }

    private fun oldSignature(name: String): Boolean {
        val upper=name.uppercase(java.util.Locale.ROOT)
        if(!upper.startsWith("META-INF/")) return false
        val base=upper.removePrefix("META-INF/")
        return !base.contains('/') && (base=="MANIFEST.MF" || base.startsWith("SIG-") ||
                base.endsWith(".SF") || base.endsWith(".RSA") || base.endsWith(".DSA") || base.endsWith(".EC"))
    }

    private fun copyChecked(zip: ZipFile, entry: ZipEntry, cap: Long, write:(ByteArray,Int)->Unit): Long {
        require(entry.size in 0..cap)
        var size=0L
        val crc=CRC32()
        zip.getInputStream(entry).use { input ->
            val buffer=ByteArray(8192)
            while(true) {
                val n=input.read(buffer)
                if(n<0) break
                size+=n
                require(size<=entry.size && size<=cap) { "ZIP entry size mismatch" }
                crc.update(buffer,0,n)
                write(buffer,n)
            }
        }
        require(size==entry.size && crc.value==entry.crc) { "ZIP CRC mismatch" }
        return size
    }

    /** New unsigned archive. Preserve all non-signature entry bytes except selected DEX.
     * apksig aligns and signs this in a separate explicit operation.
     */
    fun replaceDex(apk:File,name:String,dex:File,output:File) {
        require(dexName.matches(name) && apk.length() in 1..MAX_APK &&
            dex.length() in 112..MAX_DEX && !output.exists())
        ZipFile(apk).use { input ->
            require(input.size()<=30000)
            val seen=mutableSetOf<String>()
            var replaced=false
            var total=0L
            ZipOutputStream(output.outputStream().buffered()).use { zip ->
                for(entry in input.entries()) {
                    require(safeEntry(entry.name) && seen.add(entry.name)) { "Unsafe or duplicate ZIP entry" }
                    if(entry.isDirectory || oldSignature(entry.name)) continue
                    val target=ZipEntry(entry.name)
                    target.method=entry.method
                    if(entry.name==name) {
                        require(!replaced)
                        val data=dex.readBytes()
                        val crc=CRC32().apply { update(data) }
                        if(target.method==ZipEntry.STORED) {target.size=data.size.toLong();target.crc=crc.value}
                        zip.putNextEntry(target)
                        zip.write(data)
                        zip.closeEntry()
                        total+=data.size
                        replaced=true
                    } else {
                        if(target.method==ZipEntry.STORED) {target.size=entry.size;target.crc=entry.crc}
                        zip.putNextEntry(target)
                        total+=copyChecked(input,entry,MAX_EXPANDED-total) { bytes,n ->zip.write(bytes,0,n)}
                        zip.closeEntry()
                    }
                    require(total<=MAX_EXPANDED)
                }
            }
            require(replaced && seen.contains("AndroidManifest.xml")) { "Missing original manifest or selected DEX" }
        }
        require(output.length() in 1..MAX_APK) { "Rebuilt APK exceeds mobile limit" }
    }
}
