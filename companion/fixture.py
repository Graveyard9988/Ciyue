from pathlib import Path
folder = next(Path('app/src/main').rglob('ManageLanguagesActivity.kt')).parent
p = folder / 'ManageLanguagesActivity.kt'
s = p.read_text()
i = s.index('        val installedLanguages = db.allInstalledLanguages')
p.write_text(s[:i]+'''        val seed = File(getExternalFilesDir(null), "engUS")
        if (db.allInstalledLanguages.none { it.lang == "eng" }) {
            seed.mkdirs()
            for (filename in listOf("model.onnx", "tokens.txt", "name")) {
                assets.open("seed/" + filename).use { source ->
                    File(seed, filename).outputStream().use { source.copyTo(it) }
                }
            }
            File(getExternalFilesDir(null), "fail-once").createNewFile()
            val seedName = File(seed, "name").readText().trim()
            db.addLanguage(seedName, "eng", "US", 0, 1f, 1f, "vits-piper")
            android.util.Log.i("VoiceUI", "Seeded " + seedName)
        }
        val english = db.allInstalledLanguages.single { it.lang == "eng" }
        if (english.name != "en_US-ryan-medium") {
            check(File(seed, "model.onnx").length() > 1000000)
            check(File(seed, "tokens.txt").length() > 100)
            android.util.Log.i("VoiceUI", "Prior voice intact " + english.name)
        } else {
            check(!File(seed, "model.onnx").exists())
            check(!File(seed, "tokens.txt").exists())
            check(db.allInstalledLanguages.any { it.name == "fa_IR-gyro-medium" })
            val folder = VoiceReplacement.directory(this, english)
            check(File(folder, "model.onnx").length() > 1000000)
            check(File(folder, "tokens.txt").length() > 100)
            android.util.Log.i("VoiceUI", "Verified replacement and preserved Persian")
        }
''' + s[i:])
p = folder / "VoiceReplacement.kt"
s = p.read_text()
i = s.index("            val candidate =")
p.write_text(s[:i]+'''            if (File(root, "fail-once").delete()) {
                android.util.Log.i("VoiceUI", "Injected failure before commit")
                error("Simulated interrupted install")
            }
''' + s[i:])
