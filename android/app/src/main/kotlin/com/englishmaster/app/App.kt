package com.englishmaster.app

import android.app.Application
import android.content.Context
import androidx.room.Room
import com.englishmaster.app.ai.AiClient
import com.englishmaster.app.data.*
import com.englishmaster.app.speech.*
import com.englishmaster.core.*
import kotlinx.coroutines.*

class App : Application() {
    val container by lazy { Container(this) }
}

/** Зависимости приложения. Контент загружается один раз и живёт, пока жив процесс. */
class Container(ctx: Context, dbOverride: StudyDb? = null) {
    val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    val appFilesDir: java.io.File = ctx.filesDir
    val content: Content by lazy { Content { f -> ctx.assets.open("content/$f").bufferedReader().use { it.readText() } } }
    val settings = SettingsStore(ctx)
    val dictionary = Dictionary(ctx)
    private val db by lazy { dbOverride ?: Room.databaseBuilder(ctx, StudyDb::class.java, "study.db").build() }
    val repo by lazy { Repository(db, settings, content) }
    val ai = AiClient()
    val mic = SpeechInput(ctx, ai, settings)
    val speaker = Speaker(ctx, ai, settings, scope)
    val sounds by lazy { Sounds(ctx) }
    val path by lazy { LearningPath(content) }
    val lessons by lazy { LessonBuilder(content) }
    val checker by lazy { GrammarChecker(content.lexicon) }
    val writing by lazy { WritingEvaluator(content.lexicon, checker) }
    val speaking by lazy { SpeakingEvaluator(content.lexicon, writing) }
    val tutor by lazy { OfflineTutor(content, checker) { dictionary.find(it)?.ru } }
    val engine by lazy { DiagnosticEngine(content) }
}
