from pathlib import Path
p=next(Path('app/src/main').rglob('ManageLanguagesActivity.kt'))
s=p.read_text()
i=s.index('        binding!!.coquiModelList.adapter')
s=s[:i]+'''        val target = intent.getStringExtra("ciyue.model")
        if (target != null && (callingPackage ?: "") in setOf("org.eu.mumulhl.ciyue", "org.eu.mumulhl.ciyue.dev", "org.eu.mumulhl.ciyue.full", "org.eu.mumulhl.ciyue.full.dev") &&
            target in VoiceReplacement.targets) {
            val row = showPiperModels.indexOf(target)
            val list = binding!!.piperModelList
            if (row < 0 || intent.hasExtra("ciyue.previous")) {
                val code = Locale(target.substringBefore("_")).isO3Language
                val current = installedLanguages.firstOrNull { it.lang == code }
                VoiceReplacement.handle(this, db, current, target)
                return
            }
            list.post {
                if (!isFinishing && !isDestroyed) {
                    list.performItemClick(list, row, row.toLong())
                    fun completed() {
                        if (isFinishing || isDestroyed) return
                        if (db.allInstalledLanguages.any { it.name == target && it.type == "vits-piper" }) {
                            android.util.Log.i("VoiceUI", "installed $target")
                            setResult(RESULT_OK)
                            finish()
                        } else list.postDelayed({ completed() }, 600)
                    }
                    list.postDelayed({ completed() }, 1000)
                }
            }
        }
''' + s[i:]
p.write_text(s)

folder = p.parent
(folder / "VoiceReplacement.kt").write_text(Path(__file__).with_name("VoiceReplacement.kt").read_text())
engine = folder / "TtsEngine.kt"
s = engine.read_text().replace("    fun createTts(", "    @Synchronized\n    fun createTts(")
i = s.index('        val externalFilesDir =', s.index('    private fun initTts'))
j = s.index('        var newDataDir', i)
s = s[:i] + '''        val voice = LangDB.getInstance(context).allInstalledLanguages.single { it.lang == lang }
        val directory = VoiceReplacement.directory(context, voice)
        tts = loadModel(context, directory.absolutePath)
        ttsCache[lang] = tts!!
    }

    fun activateReplacement(code: String, region: String, candidate: OfflineTts) {
        ttsCache[code] = candidate
        if (lang == code) {
            country = region
            speakerId.value = 0
            tts = candidate
        }
    }

    @Synchronized
    fun loadModel(context: Context, modelDir: String): OfflineTts {
''' + s[j:]
i = s.index('        tts = OfflineTts(')
j = s.index('    private fun copyDataDir', i)
s = s[:i] + '''        return OfflineTts(assetManager = null, config = configDebugOff)
    }

''' + s[j:]
engine.write_text(s)
main = folder / "MainActivity.kt"
s = main.read_text()
i = s.index("        val country: String", s.index("private fun deleteLang"))
j = s.index("        if (subdirectory.exists()", i)
main.write_text(s[:i] + '''        val voice = langDB.allInstalledLanguages.first { it.lang == currentLanguage }
        val subdirectory = VoiceReplacement.directory(this, voice)

''' + s[j:])
gradle = Path("app/build.gradle.kts")
gradle.write_text(gradle.read_text().replace('applicationId = "org.woheller69.ttsengine"', 'applicationId = "org.woheller69.ttsengine.ciyue"'))
strings = Path("app/src/main/res/values/strings.xml")
strings.write_text(strings.read_text().replace(">SherpaTTS<", ">SherpaTTS (Ciyue)<"))
