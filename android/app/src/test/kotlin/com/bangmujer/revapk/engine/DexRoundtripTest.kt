package com.bangmujer.revapk.engine

import com.android.tools.smali.dexlib2.DexFileFactory
import org.junit.Test
import org.junit.Assert.*
import java.io.File
import java.nio.file.Files
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipOutputStream

class DexRoundtripTest {
    @Test fun realSmaliAssemblyDisassemblyAndRepack() {
        val root=Files.createTempDirectory("revapk-smali").toFile().canonicalFile
        try{
            val source=File(root,"source").apply{mkdir()}
            File(source,"Demo.smali").writeText("""
                .class public Lcom/example/owned/Demo;
                .super Ljava/lang/Object;
                .method public static hello()Ljava/lang/String;
                    .registers 1
                    const-string v0, "Hello fixture"
                    return-object v0
                .end method
            """.trimIndent())
            val original=File(root,"original.dex")
            DexRoundtrip.assemble(source,original,28)
            val decoded=File(root,"decoded")
            val api=DexRoundtrip.disassemble(original,decoded)
            val file=DexRoundtrip.sourceFiles(decoded).single()
            assertTrue(file.readText().contains("Hello fixture"))
            file.writeText(file.readText().replace("Hello fixture","Edited fixture"))
            val rebuilt=File(root,"rebuilt.dex")
            DexRoundtrip.assemble(decoded,rebuilt,api,original)
            assertEquals("Lcom/example/owned/Demo;",DexFileFactory.loadDexFile(rebuilt,null).classes.single().type)
            val apk=File(root,"fixture.apk")
            val manifest=byteArrayOf(3,0,8,0)
            ZipOutputStream(apk.outputStream()).use { zip ->
                for((name,bytes) in listOf("classes.dex" to original.readBytes(),"AndroidManifest.xml" to manifest,
                    "assets/example.txt" to "Legitimate asset".toByteArray(),"META-INF/OLD.SF" to "old signature".toByteArray())){
                    zip.putNextEntry(ZipEntry(name));zip.write(bytes);zip.closeEntry()
                }
            }
            val output=File(root,"rebuilt.apk")
            DexRoundtrip.replaceDex(apk,"classes.dex",rebuilt,output)
            ZipFile(output).use { zip ->
                assertArrayEquals(manifest,zip.getInputStream(zip.getEntry("AndroidManifest.xml")).readBytes())
                assertArrayEquals(rebuilt.readBytes(),zip.getInputStream(zip.getEntry("classes.dex")).readBytes())
                assertNull(zip.getEntry("META-INF/OLD.SF"))
                assertEquals("Legitimate asset",zip.getInputStream(zip.getEntry("assets/example.txt")).reader().readText())
            }
        }finally{root.deleteRecursively()}
    }
}
