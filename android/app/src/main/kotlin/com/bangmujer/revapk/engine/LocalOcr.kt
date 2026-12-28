package com.bangmujer.revapk.engine

import android.graphics.BitmapFactory
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel

/** Bundled Latin-script OCR. No network request or persistent image required. */
object LocalOcr {
    fun recognize(bytes:ByteArray,result:MethodChannel.Result) {
        require(bytes.size in 1..2*1024*1024) { "Image must be at most 2 MiB" }
        val bounds=BitmapFactory.Options().apply {inJustDecodeBounds=true}
        BitmapFactory.decodeByteArray(bytes,0,bytes.size,bounds)
        require(bounds.outWidth in 1..4096 && bounds.outHeight in 1..4096 &&
            bounds.outWidth.toLong()*bounds.outHeight<=8_000_000 &&
            bounds.outMimeType in listOf("image/png","image/jpeg")) { "Unsupported image dimensions or format" }
        val bitmap=BitmapFactory.decodeByteArray(bytes,0,bytes.size) ?:error("Image decode failed")
        val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        try {
            recognizer.process(InputImage.fromBitmap(bitmap,0)).addOnCompleteListener { task ->
                try {
                    if(task.isSuccessful) result.success(task.result.text.take(32768))
                    else result.error("OCR_FAILED","Local text recognition failed",null)
                }finally{recognizer.close();bitmap.recycle()}
            }
        }catch(e:Exception){recognizer.close();bitmap.recycle();throw e}
    }
}
