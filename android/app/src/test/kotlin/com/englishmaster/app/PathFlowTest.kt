package com.englishmaster.app

import android.app.AlarmManager
import android.app.NotificationManager
import android.graphics.Bitmap
import androidx.compose.ui.semantics.*
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.test.core.app.ActivityScenario
import androidx.test.core.app.ApplicationProvider
import com.englishmaster.app.data.*
import com.englishmaster.core.*
import kotlinx.coroutines.*
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File
import java.time.*

/** Дорожка уроков: проходит целый раздел так, как это делает ученик. */
@RunWith(RobolectricTestRunner::class)
class PathFlowTest {
    @get:Rule val ui = createEmptyComposeRule()
    private val app = ApplicationProvider.getApplicationContext<App>(); private val c = app.container
    private val out = File("build/screens").apply { mkdirs() }; private val shots = HashSet<String>()

    private fun has(t: String, sub: Boolean = false) = ui.onAllNodesWithText(t, sub).fetchSemanticsNodes().isNotEmpty()
    private fun wait(t: String, sub: Boolean = false) = ui.waitUntil(20_000) { has(t, sub) }
    private fun shot(n: String) { if (!shots.add(n)) return; ui.waitForIdle(); ui.runOnIdle { (ui.onAllNodes(isRoot()).fetchSemanticsNodes().last().root as androidx.compose.ui.platform.ViewRootForTest).view.rootView.let { v -> Bitmap.createBitmap(v.width, v.height, Bitmap.Config.ARGB_8888).also { b -> v.draw(android.graphics.Canvas(b)) } } }.let { b -> File(out, "$n.png").outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 90, it) } } }
    private fun tap(t: String, sub: Boolean = false) { wait(t, sub); val n = ui.onAllNodes(hasText(t, sub) and hasClickAction() and isEnabled()).onFirst(); runCatching { n.performScrollTo() }; n.performClick(); ui.waitForIdle() }
    private fun texts() = ui.onAllNodes(hasClickAction() and isEnabled(), true).fetchSemanticsNodes().flatMap { it.config.getOrElseNullable(SemanticsProperties.Text) { null }.orEmpty().map { t -> t.text } + it.children.flatMap { k -> k.config.getOrElseNullable(SemanticsProperties.Text) { null }.orEmpty().map { t -> t.text } } }
    private fun seed(l: Level) = runBlocking { c.repo.saveReport(c.engine.report(c.repo.today, Skill.entries.map { SkillResult(it, l, Confidence.MEDIUM, 10, 7) }, emptyList(), 0, 0)); c.settings.update { it.copy(welcomeSeen = true, name = "Анна") } }
    private fun openStep(kind: String) { ui.waitUntil(20_000) { ui.onAllNodes(hasContentDescription("можно начать", true)).fetchSemanticsNodes().isNotEmpty() }; ui.onAllNodes(hasContentDescription("$kind, раздел 1,", true) and hasContentDescription("можно начать", true)).onFirst().performClick(); ui.waitForIdle() }

    /** Решает урок до конца, определяя задание по экрану. [fail] — ошибиться в первом подходящем задании. */
    private fun solve(n: PathNode, fail: Boolean = false, allWrong: Boolean = false) {
        val t = c.content.topic(n.topicId)!!; val words = c.content.words.filter { it.curated && it.level == t.level }; var wrong = fail; var guard = 0
        val phrases = c.content.listening.firstOrNull { it.id == n.material }?.lines.orEmpty().map { Pair2(it.text, "") } + t.examples + words.map { Pair2(it.example, it.exampleRu) }
        while (!has("Продолжить") && !has("Попробовать ещё раз")) { assertTrue("${++guard}", guard < 60)
            when {
                has("Дальше") -> tap("Дальше")
                has("Новое слово") -> { shot("40_learn"); tap("Запомнил", true) }
                has("Найдите пары") -> { val on = texts(); val p = words.filter { it.id in on }
                    val m = p.mapNotNull { w -> w.ru.split(';', '(').first().trim().takeIf { it in on }?.let { w.id to it } }; assertEquals(5, m.size)
                    tap(m[0].first); tap(m[1].second); ui.mainClock.advanceTimeBy(800); ui.waitForIdle(); tap(m[0].first); tap(m[0].second); shot("41_match"); m.drop(1).forEach { tap(it.second); tap(it.first) }; ui.waitUntil(10_000) { !has("Найдите пары") || has("Продолжить") } }
                has("Соберите перевод") || has("Соберите то, что услышали") -> { val listen = has("Соберите то, что услышали"); val bank = texts()
                    val e = phrases.first { p -> (if (listen) true else has(p.ru)) && Sentences.tokens(p.en).size in 3..10 && Sentences.tokens(p.en).groupBy { it.lowercase() }.all { (w, k) -> bank.count { it.equals(w, true) } >= k.size } && (!listen || c.speakerText() == p.en) }
                    if (wrong) { tap(bank.first { b -> Sentences.tokens(e.en).any { it.equals(b, true) } }); tap("Проверить"); wait("Пока неверно"); shot("43_wrong"); wrong = false }
                    else { Sentences.tokens(e.en).forEach { w -> val l = texts().last { it.equals(w, true) }; val k = ui.onAllNodes(hasText(l) and hasClickAction() and isEnabled()); k[k.fetchSemanticsNodes().lastIndex].performScrollTo().performClick(); ui.waitForIdle() }; shot(if (listen) "44_listen" else "42_build"); tap("Проверить"); assertFalse(e.en, has("Пока неверно")); shot("45_right") } }
                has("К вопросам") -> { shot(if (n.kind == NodeKind.TEXT) "54_text" else "55_audio"); if (n.kind == NodeKind.AUDIO) { ui.onNode(hasText("К вопросам") and hasClickAction()).assertIsNotEnabled(); ui.onNodeWithContentDescription("Слушать запись").performClick(); ui.waitForIdle() }; tap("К вопросам") }
                n.material != null && has("Показать текст") && !has("Дальше") && shots.add("open") -> { tap("Показать текст"); shot("56_question"); tap("Скрыть текст") }
                has("Вставьте слово", true) || has("Какое слово пропущено", true) || has("Как это сказать по-английски", true) -> { val on = texts()
                    val e = (0..400).firstNotNullOf { s -> c.lessons.lesson(n, rnd = kotlin.random.Random(s)).filterIsInstance<Exercise.Choice>().firstOrNull { it.q.id.startsWith("path:") && has(it.q.prompt) && it.q.answers.first() in on } }
                    tap(e.q.answers.first()); shot(if (e.line != null) "58_gap_audio" else "57_gap"); tap("Проверить"); assertFalse(has("Пока неверно")) }
                has("Произнесите вслух") -> { shot("46_speak"); tap("Сейчас не могу говорить") }
                !has("Проверить") -> { Thread.sleep(50); ui.waitForIdle() } // результат ещё записывается
                else -> { val all = t.exercises + t.test + (c.content.reading.flatMap { it.questions } + c.content.listening.flatMap { it.questions }).filter { it.id.startsWith("${n.material}_") }; val q = all.firstOrNull { has(it.prompt) } ?: n.words.map { c.content.word(it)!! }.firstNotNullOf { w -> (0..2).map { WordQuiz.make(w, c.content.words, it, kotlin.random.Random(1)) }.firstOrNull { has(it.prompt) } }
                    val good = !wrong && !allWrong
                    if (q.isChoice) tap(if (good) q.answers.first() else texts().first { x -> x !in q.answers && x != "Проверить" }) else ui.onNode(hasSetTextAction()).performTextInput(if (good) q.answers.first() else "zzz")
                    shot("47_choice"); tap("Проверить"); if (!good) { wait("Пока неверно"); shot("43_wrong"); wrong = false } }
            } }
    }
    private fun Container.speakerText() = speaker.playing.value ?: lastPlayed
    private var lastPlayed: String? = null

    @Test fun `whole unit`() {
        seed(Level.A0); val watcher = c.scope.launch(Dispatchers.Unconfined) { c.speaker.playing.collect { if (it != null) lastPlayed = it } }
        ActivityScenario.launch(MainActivity::class.java).use {
            wait("План на сегодня"); shot("39_path"); val u = c.path.units[0]
            assertEquals(1, ui.onAllNodes(hasContentDescription("можно начать", true)).fetchSemanticsNodes().size)
            // закрытый урок объясняет, почему он закрыт
            ui.onAllNodes(hasContentDescription("закрыт", true)).onFirst().performClick(); wait("Этот урок откроется", true); shot("39b_locked"); ui.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsActions.Dismiss)).onFirst().performSemanticsAction(SemanticsActions.Dismiss); ui.waitUntil(5000) { !has("Этот урок откроется", true) }
            for ((i, n) in u.nodes.withIndex()) {
                openStep(n.kind.titleRu); wait("Начать урок"); if (i == 0) shot("39a_sheet"); tap("Начать урок")
                if (n.kind == NodeKind.RULE) { wait("Понятно, начнём"); shot("40a_rule"); tap("Понятно, начнём") }
                if (n.kind == NodeKind.TEST) { solve(n, allWrong = true); wait("Почти получилось"); shot("49_fail"); assertTrue(runBlocking { c.repo.dao.allCompletions().none { it.refId == n.id } }); tap("Попробовать ещё раз") }
                solve(n, fail = i == 0); wait("Продолжить"); shot(if (n.kind == NodeKind.TEST) "50_unit" else "48_finish")
                val done = runBlocking { c.repo.dao.allCompletions().single { it.refId == n.id } }; if (i == 0) assertTrue("${done.score}", done.score in 50..99) else assertEquals(n.id, 100, done.score)
                if (n.kind == NodeKind.WORDS) n.words.forEach { w -> assertTrue(w, runBlocking { c.repo.dao.word(w)!!.active }) }
                tap("Продолжить")
            }
            // материалы уроков отмечены и в разделе «Навыки»
            assertTrue(runBlocking { c.repo.dao.allCompletions().map { it.refId }.containsAll(u.nodes.mapNotNull { it.material }) })
            assertTrue(runBlocking { c.repo.dao.topic(u.topic.id)!!.passed }); ui.waitUntil(20_000) { ui.onAllNodes(hasContentDescription("раздел 2,", true) and hasContentDescription("можно начать", true)).fetchSemanticsNodes().size == 1 }; shot("51_path2")
            // выход посреди урока переспрашивает
            ui.onNode(hasContentDescription("можно начать", true)).performClick(); tap("Начать урок"); tap("Запомнил", true); ui.onNodeWithContentDescription("Закрыть урок").performClick(); wait("Выйти из урока?"); shot("52_leave"); tap("Выйти"); wait("План на сегодня")
            assertEquals(0, runBlocking { c.repo.dao.allCompletions().count { it.refId.contains(c.path.units[1].topic.id) } })
        }
        watcher.cancel()
    }

    @Test fun `known levels are open and dark theme works`() {
        seed(Level.A2); runBlocking { c.settings.update { it.copy(theme = ThemeMode.DARK) } }
        ActivityScenario.launch(MainActivity::class.java).use { ui.waitUntil(20_000) { ui.onAllNodes(hasContentDescription("можно начать", true)).fetchSemanticsNodes().isNotEmpty() }; wait("B1", true); shot("53_path_dark") }
    }

    @Test fun `reminder time`() {
        val z = ZoneId.of("Europe/Moscow"); val now = ZonedDateTime.of(2026, 1, 5, 18, 0, 0, 0, z)
        assertEquals(now.plusHours(1), Reminder.nextTime(19 * 60, now)); assertEquals(now.plusDays(1), Reminder.nextTime(18 * 60, now)); assertEquals(now.plusDays(1).minusMinutes(1), Reminder.nextTime(18 * 60 - 1, now))
    }

    @Config(sdk = [30]) @Test fun `reminder is exact before android 12`() {
        val am = shadowOf(app.getSystemService(AlarmManager::class.java)); Reminder.schedule(app, 600); assertEquals(0L, am.scheduledAlarms.single().windowLengthMs)
    }

    @Config(sdk = [34]) @Test fun `reminder comes only on idle days`() {
        val nm = app.getSystemService(NotificationManager::class.java); val am = shadowOf(app.getSystemService(AlarmManager::class.java)); shadowOf(app).grantPermissions(android.Manifest.permission.POST_NOTIFICATIONS)
        fun fire() { am.scheduledAlarms.clear(); runBlocking { Reminder.fired(app, c, byAlarm = true) } }
        runBlocking { c.settings.update { it.copy(remindAt = 1140) } }
        fire(); assertEquals(1, nm.activeNotifications.size); assertEquals(1, am.scheduledAlarms.size)
        nm.cancelAll(); runBlocking { c.repo.addXp(5) }; fire(); assertEquals(0, nm.activeNotifications.size); assertEquals(1, am.scheduledAlarms.size)
        Reminder.schedule(app, -1); assertEquals(0, am.scheduledAlarms.size)
    }
}
