package com.bangmujer.revapk.engine

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import io.flutter.plugin.common.MethodChannel
import org.junit.Test
import org.junit.Assert.*
import org.junit.runner.RunWith
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

@RunWith(AndroidJUnit4::class)
class NativeDeviceTest {
    @Test fun actualSmaliEngineOnAndroid() {
        val root=File(InstrumentationRegistry.getInstrumentation().targetContext.cacheDir,
            "native-test-"+UUID.randomUUID()).canonicalFile
        assertTrue(root.mkdir())
        try{
            val source=File(root,"src").apply{mkdir()}
            File(source,"Fixture.smali").writeText("""
                .class public Lcom/example/owned/Fixture;
                .super Ljava/lang/Object;
                .method public static message()Ljava/lang/String;
                    .registers 1
                    const-string v0, "Device fixture"
                    return-object v0
                .end method
            """.trimIndent())
            val dex=File(root,"fixture.dex")
            DexRoundtrip.assemble(source,dex,28)
            val decoded=File(root,"decoded")
            val api=DexRoundtrip.disassemble(dex,decoded)
            val file=DexRoundtrip.sourceFiles(decoded).single()
            assertTrue(file.readText().contains("Device fixture"))
            file.writeText(file.readText().replace("Device fixture","Updated fixture"))
            DexRoundtrip.assemble(decoded,File(root,"new.dex"),api,dex)
        }finally{root.deleteRecursively()}
    }
    @Test fun bundledLocalOcrOnGeneratedImage() {
        val bitmap=Bitmap.createBitmap(650,140,Bitmap.Config.ARGB_8888)
        val canvas=Canvas(bitmap)
        canvas.drawColor(Color.WHITE)
        canvas.drawText("REVAPK TEST",24f,95f,Paint(Paint.ANTI_ALIAS_FLAG).apply{
            color=Color.BLACK;textSize=68f
        })
        val png=ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG,100,png)
        bitmap.recycle()
        val latch=CountDownLatch(1)
        var text:String?=null
        var failure:String?=null
        LocalOcr.recognize(png.toByteArray(),object:MethodChannel.Result{
            override fun success(result:Any?){text=result as? String;latch.countDown()}
            override fun error(code:String,message:String?,details:Any?){failure="$code $message";latch.countDown()}
            override fun notImplemented(){failure="not implemented";latch.countDown()}
        })
        assertTrue("OCR timed out",latch.await(60,TimeUnit.SECONDS))
        assertNull(failure)
        assertTrue("OCR did not identify fixture",text.orEmpty().uppercase().contains("REVAPK"))
    }
}
