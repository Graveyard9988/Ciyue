package org.eu.mumulhl.ciyue

import ai.onnxruntime.OrtEnvironment
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import java.security.MessageDigest
import java.util.zip.ZipFile
import org.eu.mumulhl.ciyue.screenocr.OcrEngine
import org.eu.mumulhl.ciyue.screenocr.ScreenOcrSettings
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assume.assumeTrue
import org.junit.Test

class SpeechOcrRuntimeTest {
    // Activate Store Ketab v10 first and pass -e ketabV10 true to instrumentation.
    @Test
    fun activeKetabV10RecognizesPersianOffline() {
        assumeTrue(InstrumentationRegistry.getArguments().getString("ketabV10") == "true")
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val model = ScreenOcrSettings.activeModels(context).single { "persian" in it.scripts }
        val keys = File(model.directory, "keys.txt").readBytes()
        val digest = MessageDigest.getInstance("SHA-256").digest(keys)
        assertEquals(
            "05320d7f91c493157df95e0c34528a6b3022ce17bfbc58185ac17c398044a78a",
            digest.joinToString("") { "%02x".format(it) },
        )
        val bitmap = Bitmap.createBitmap(640, 160, Bitmap.Config.ARGB_8888)
        try {
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.BLACK
                textSize = 64f
                textAlign = Paint.Align.CENTER
            }
            val canvas = Canvas(bitmap)
            canvas.drawColor(Color.WHITE)
            canvas.drawText("سلام دنیا", 320f, 100f, paint)
            OcrEngine(listOf(model)).use { engine ->
                assertEquals("سلام دنیا", engine.recognize(bitmap).text.trim())
            }
        } finally {
            bitmap.recycle()
        }
    }

    @Test
    fun installedApksContainNoOnnxModels() {
        val app = InstrumentationRegistry.getInstrumentation().targetContext.applicationInfo
        for (path in listOf(app.sourceDir) + app.splitSourceDirs.orEmpty().toList()) {
            ZipFile(path).use { apk ->
                for (entry in apk.entries().asSequence()) {
                    assertFalse("Unexpected model in $path: ${entry.name}",
                        entry.name.endsWith(".onnx", ignoreCase = true))
                }
            }
        }
    }

    @Test
    fun speechLibraryLoadsAfterOcrInitializesOnnxRuntime() {
        OrtEnvironment.getEnvironment()
        System.loadLibrary("sherpa-onnx-c-api")
    }
}
