package com.k2fsa.sherpa.onnx.tts.engine

import android.app.Activity
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.ProgressBar
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.atomic.AtomicBoolean

object VoiceReplacement {
    val targets = setOf("en_US-ryan-medium", "fa_IR-gyro-medium")
    private val active = AtomicBoolean()
    private const val key = "ciyue.previous"
    private const val failure = Activity.RESULT_FIRST_USER + 1

    fun directory(context: Context, voice: Language): File {
        val root = checkNotNull(context.getExternalFilesDir(null))
        if (voice.name in targets) {
            val replacement = File(root, "ciyue-" + voice.id + "-" + voice.name)
            if (replacement.isDirectory) return replacement
        }
        return File(root, voice.lang + voice.country)
    }

    private fun token(voice: Language) = listOf(
        voice.id, voice.lang, voice.country, voice.type, voice.name
    ).joinToString(":")

    fun handle(activity: Activity, db: LangDB, current: Language?, target: String) {
        require(target in targets)
        val expected = activity.intent.getStringExtra(key)
        when {
            current == null -> activity.setResult(failure)
            current.name == target && current.type == "vits-piper" ->
                activity.setResult(Activity.RESULT_OK)
            expected == null -> activity.setResult(
                Activity.RESULT_FIRST_USER, Intent().putExtra(key, token(current))
            )
            expected != token(current) || !active.compareAndSet(false, true) ->
                activity.setResult(failure)
            else -> {
                activity.setContentView(ProgressBar(activity))
                Thread {
                    val result = runCatching { replace(activity, db, current, target) }
                    result.exceptionOrNull()?.let { Log.e("VoiceUI", "Replacement failed", it) }
                    active.set(false)
                    activity.runOnUiThread {
                        if (!activity.isDestroyed && !activity.isFinishing) {
                            activity.setResult(if (result.isSuccess) Activity.RESULT_OK else failure)
                            activity.finish()
                        }
                    }
                }.start()
                return
            }
        }
        activity.finish()
    }

    private fun fetch(url: String, file: File, limit: Long) {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 15000
            connection.readTimeout = 45000
            check(connection.responseCode == 200)
            check(connection.url.protocol == "https")
            val length = connection.contentLength.toLong()
            connection.inputStream.use { input ->
                file.outputStream().use { output ->
                    val buffer = ByteArray(65536)
                    var total = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        total += count
                        check(total <= limit)
                        output.write(buffer, 0, count)
                    }
                    check(total > 0 && (length < 0 || total == length))
                    output.fd.sync()
                }
            }
        } finally {
            connection.disconnect()
        }
    }

    private fun replace(activity: Activity, db: LangDB, old: Language, target: String) {
        val root = checkNotNull(activity.getExternalFilesDir(null))
        val before = directory(activity, old)
        val stage = File(root, "ciyue-" + old.id + "-" + target)
        check(before != stage)
        if (stage.exists()) check(stage.deleteRecursively())
        check(stage.mkdir())
        var committed = false
        try {
            val model = File(stage, "model.onnx")
            val tokens = File(stage, "tokens.txt")
            var fetched = false
            for (repo in listOf("csukuangfj", "csukuangfj2")) {
                val base = "https://huggingface.co/$repo/vits-piper-$target/resolve/main/"
                try {
                    fetch(base + target + ".onnx", model, 256L * 1024 * 1024)
                    fetch(base + "tokens.txt", tokens, 1024L * 1024)
                    check(model.length() > 1000000 && tokens.length() > 100)
                    fetched = true
                    break
                } catch (e: java.io.IOException) {
                    Log.w("VoiceUI", "Download failed from $repo")
                }
            }
            check(fetched && !activity.isFinishing && !activity.isDestroyed)
            val candidate = TtsEngine.loadModel(activity, stage.absolutePath)
            check(candidate.sampleRate() > 0)
            synchronized(TtsEngine) {
                synchronized(db) {
                    check(!activity.isFinishing && !activity.isDestroyed)
                    val now = db.allInstalledLanguages.single { it.lang == old.lang }
                    check(token(now) == token(old))
                    val values = ContentValues().apply {
                        put("ModelName", target)
                        put("ModelType", "vits-piper")
                        put("Country", target.substring(3, 5))
                        put("SpeakerID", 0)
                    }
                    check(db.writableDatabase.update("Languages", values, "ID = ? AND ModelName = ?",
                        arrayOf(old.id.toString(), old.name)) == 1)
                    committed = true
                    TtsEngine.activateReplacement(old.lang, target.substring(3, 5), candidate)
                }
            }
            Log.i("VoiceUI", "Replaced " + old.lang + " with " + target)
            if (before.parentFile == root && before.name.matches(Regex("[a-z]{3}([a-zA-Z]{2,3})?"))) {
                File(before, "model.onnx").delete()
                File(before, "tokens.txt").delete()
                before.delete()
            }
        } finally {
            if (!committed) stage.deleteRecursively()
        }
    }
}
