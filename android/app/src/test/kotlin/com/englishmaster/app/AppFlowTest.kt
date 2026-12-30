package com.englishmaster.app

import android.graphics.Bitmap
import androidx.compose.ui.semantics.*
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.core.app.ApplicationProvider
import com.englishmaster.app.data.ThemeMode
import com.englishmaster.app.ui.*
import com.englishmaster.core.*
import kotlinx.coroutines.runBlocking
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File

/** Проходит приложение так, как это делает ученик: первый запуск, диагностика, программа, все разделы. */
@RunWith(RobolectricTestRunner::class)
class AppFlowTest {
    @get:Rule val ui = createAndroidComposeRule<MainActivity>()
    private val c get() = ApplicationProvider.getApplicationContext<App>().container
    private val out = File("build/screens").apply { mkdirs() }

    private fun wait(text: String, sub: Boolean = false) = try { ui.waitUntil(20_000) { ui.onAllNodesWithText(text, sub).fetchSemanticsNodes().isNotEmpty() } } catch (e: ComposeTimeoutException) { throw AssertionError("Нет «$text». На экране: " + ui.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text)).fetchSemanticsNodes().flatMap { it.config[SemanticsProperties.Text].map { t -> t.text } }.take(40), e) }
    private fun shot(n: String) { ui.waitForIdle(); ui.runOnIdle { (ui.onAllNodes(isRoot()).fetchSemanticsNodes().last().root as androidx.compose.ui.node.RootForTest as androidx.compose.ui.platform.ViewRootForTest).view.rootView.let { v -> Bitmap.createBitmap(v.width, v.height, Bitmap.Config.ARGB_8888).also { b -> v.draw(android.graphics.Canvas(b)) } } }.let { b -> File(out, "$n.png").outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 90, it) } } }
    private fun tap(t: String, sub: Boolean = false) { wait(t, sub); val n = ui.onAllNodes(hasText(t, sub) and hasClickAction()).onFirst(); runCatching { n.performScrollTo() }; n.performClick(); ui.waitForIdle() }
    private fun back() { ui.onNodeWithContentDescription("Назад").performClick(); ui.waitForIdle() }
    private fun options(q: Question) = (listOf(q.prompt) + q.options).all { ui.onAllNodes(hasText(it)).fetchSemanticsNodes().isNotEmpty() }

    @Test fun `learner path`() {
        // 1. без диагностики обучение недоступно
        wait("Начать диагностику"); assertTrue(ui.onAllNodesWithText("Навыки").fetchSemanticsNodes().isEmpty()); shot("01_welcome")
        ui.onNode(hasSetTextAction()).performTextInput("Анна"); tap("Начать диагностику")
        // 2. грамматика и словарь: знает всё до A2, дальше «Не знаю»
        val all = c.content.grammar.flatMap { t -> (t.exercises + t.test).map { t.level to it } }
        wait("📐", true); shot("02_intro"); tap("Начать"); var n = 0
        while (ui.onAllNodesWithText("Вопрос ", true).fetchSemanticsNodes().isNotEmpty() && ui.onAllNodesWithText("🗂️", true).fetchSemanticsNodes().isEmpty()) {
            val (lv, q) = all.first { options(it.second) }; if (n == 2) shot("03_question"); assertTrue(++n < 60)
            if (lv <= Level.A2) { if (q.isChoice) tap(q.answers.first()) else ui.onNode(hasSetTextAction()).performTextInput(q.answers.first()); tap("Ответить") } else tap("Не знаю")
        }
        wait("🗂️", true); tap("Начать"); n = 0
        while (ui.onAllNodesWithText("Вопрос ", true).fetchSemanticsNodes().isNotEmpty()) { assertTrue(++n < 60); tap("Не знаю") }
        // 3. чтение: всё верно в первом тексте, дальше не знает
        wait("📖", true); tap("Начать"); n = 0
        while (ui.onAllNodesWithText("Не знаю").fetchSemanticsNodes().isNotEmpty()) {
            if (n == 0) shot("04_reading"); val t = c.content.reading.first { r -> r.questions.all { options(it) } }
            if (n++ == 0) t.questions.forEach { tap(it.answers.first()) } else { val k = ui.onAllNodesWithText("Не знаю"); repeat(k.fetchSemanticsNodes().size) { i -> k[i].performScrollTo().performClick() } }
            tap("Ответить"); assertTrue(n < 20)
        }
        // 4. аудирование начинается только после прослушивания
        wait("🎧", true); tap("Начать"); wait("Слушать"); shot("05_listening"); ui.onNodeWithText("Ответить").assertIsNotEnabled()
        runBlocking { c.ai.refresh(com.englishmaster.app.data.Settings()) }
        ui.activityRule.scenario.recreate(); wait("Слушать")
        ui.onNodeWithText("Слушать").performScrollTo().performClick()
        while (ui.onAllNodesWithText("Не знаю").fetchSemanticsNodes().isNotEmpty()) { val k = ui.onAllNodesWithText("Не знаю"); repeat(k.fetchSemanticsNodes().size) { i -> k[i].performScrollTo().performClick() }
            if (ui.onAllNodes(hasText("Слушать") and isEnabled()).fetchSemanticsNodes().isNotEmpty()) tap("Слушать"); tap("Ответить") }
        // 5. письмо с типичными ошибками
        wait("✍️", true); tap("Начать"); wait("Отправить на проверку"); ui.onNode(hasSetTextAction()).performTextInput("My name is Anna. I am from Russia. I live in Moscow with my family. I like music and books. My brother is a doctor and he work every day. I have two cats at home.")
        shot("06_writing"); tap("Отправить на проверку")
        ui.waitUntil(20_000) { ui.onAllNodesWithText("🎙️", true).fetchSemanticsNodes().isNotEmpty() || ui.onAllNodesWithText("Закончить раздел").fetchSemanticsNodes().isNotEmpty() }
        if (ui.onAllNodesWithText("Закончить раздел").fetchSemanticsNodes().isNotEmpty()) tap("Закончить раздел")
        // 6. речь честно остаётся без оценки
        wait("🎙️", true); tap("Сейчас не могу, пропустить")
        wait("Результаты диагностики"); wait("Навыки"); shot("07_report")
        val rep = runBlocking { c.repo.latest()!! }
        assertNull(rep.level(Skill.SPEAKING)); assertEquals(Level.A2, rep.level(Skill.GRAMMAR)); assertEquals(Level.A0, rep.level(Skill.VOCABULARY)); assertEquals(Level.A0, rep.level(Skill.LISTENING)); assertNotNull(rep.level(Skill.WRITING)); assertTrue(rep.level(Skill.READING)!! <= Level.A1)
        tap("Перейти к программе"); wait("План на сегодня"); shot("08_path"); tap("План на сегодня"); wait("Задания на сегодня"); wait("Здравствуйте, Анна!"); ui.waitUntil(10_000) { runBlocking { c.repo.dao.planDay(c.repo.today).isNotEmpty() } }; ui.waitForIdle(); shot("08_home")
        // 7. программа на пять сроков
        tap("Вся программа"); wait("Цели на", true); listOf("30 дней", "3 месяца", "6 месяцев", "12 месяцев").forEach { tap(it) }; wait("Показать ещё", true); shot("09_plan"); back(); back()
        sections()
    }

    private fun sections() {
        tap("Навыки"); wait("Grammar"); shot("10_skills")
        // грамматика: урок, упражнения, разбор ответа, тест
        tap("Grammar"); wait("Сдано тем", true); shot("11_grammar"); val t = c.content.grammar[2]; tap(t.title); wait("Правила"); shot("12_topic"); tap("К упражнениям")
        answer(t.exercises.first(), false); wait("Правильный ответ", true); shot("13_exercise"); tap("Дальше"); t.exercises.drop(1).forEachIndexed { i, q -> answer(q, true); tap(if (i < t.exercises.size - 2) "Дальше" else "Завершить") }
        tap("Перейти к тесту"); wait("Вопрос 1 из", true); repeat(t.test.size) { i -> answer(t.test.first { options(it) }, true); tap(if (i < t.test.size - 1) "Дальше" else "Завершить") }; wait("Тема сдана"); shot("14_test"); assertTrue(runBlocking { c.repo.dao.topic(t.id)!!.passed }); tap("Готово"); wait("Сдано тем: 1", true); back()
        // словарь
        tap("Vocabulary"); wait("Начать занятие"); shot("15_vocabulary"); tap("Начать занятие"); wait("Показать ответ"); tap("Показать ответ"); wait("Забыл"); shot("16_card"); tap("Хорошо"); back()
        tap("Словарь"); ui.onNode(hasSetTextAction()).performTextInput("книга"); wait("book"); shot("17_dictionary"); tap("book"); wait("Учить это слово"); shot("18_word"); tap("Учить это слово"); ui.waitUntil(5000) { runBlocking { c.repo.dao.word("book")?.favorite == true } }; ui.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }; ui.waitForIdle(); if (ui.onAllNodesWithText("Добавлено в карточки").fetchSemanticsNodes().isNotEmpty()) ui.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        ui.waitForIdle(); while (ui.onAllNodesWithText("Writing").fetchSemanticsNodes().isEmpty()) back()
        // чтение и аудирование
        tap("Reading"); val r = c.content.reading.first(); tap(r.title); wait("Сложные выражения"); shot("19_reading"); tap("Ответить на вопросы"); r.questions.forEachIndexed { i, q -> answer(q, true); tap(if (i < r.questions.lastIndex) "Дальше" else "Завершить") }; wait("Текст понят хорошо"); tap("Готово"); back()
        tap("Listening"); val l = c.content.listening.first(); tap(l.title); wait("Скорость"); ui.onNodeWithContentDescription("Слушать").performClick(); wait("Вопрос 1 из", true); shot("20_listening"); l.questions.forEachIndexed { i, q -> answer(q, true); tap(if (i < l.questions.lastIndex) "Дальше" else "Завершить") }; wait("Текст записи"); shot("21_transcript"); back(); back()
        // речь
        tap("Speaking"); wait("Диалоги"); shot("22_speaking"); tap("Произношение"); wait("Фраза 1", true); shot("23_drill"); back(); tap("Ответы на вопросы"); wait("Другой вопрос"); back(); val s = c.content.speaking.scenarios.first(); tap(s.titleRu); wait("Подсказать ответ"); tap("Подсказать ответ"); shot("24_dialog"); back(); back()
        // письмо
        tap("Writing"); val w = c.content.writing.first(); tap(w.titleRu); wait("Проверить"); ui.onNode(hasSetTextAction()).performTextInput("Hello! My name is Anna. I am from Russia and I am a student. She go to school with me every day. I likes music."); tap("Проверить"); wait("Ошибки"); shot("25_review"); back(); back()
        // преподаватель без модели
        tap("Учитель"); wait("не подключена", true); shot("26_teacher"); tap("Объясни Present Simple"); wait("Офлайн-помощник"); shot("27_teacher_answer"); tap("Экзаменатор", true); tap("Проверь мои знания"); wait("Проверить"); shot("28_examiner"); tap("Переводчик", true); tap("borrow"); wait("Офлайн-помощник"); tap("Аналитик", true); tap("Разбери мой прогресс"); wait("Офлайн-помощник"); shot("29_analyst")
        // прогресс и настройки
        tap("Прогресс"); wait("Календарь"); shot("30_progress"); tap("Настройки"); wait("ИИ-модель"); shot("31_settings"); tap("О приложении"); wait("Источники и лицензии"); back()
        runBlocking { c.settings.update { it.copy(theme = ThemeMode.DARK) } }; ui.waitForIdle(); tap("Уроки"); wait("План на сегодня"); shot("32_dark_home"); tap("Прогресс"); wait("Календарь"); shot("33_dark_progress")
        // 8. прогресс сохраняется после пересоздания экрана
        ui.activityRule.scenario.recreate(); tap("Уроки"); tap("План на сегодня"); wait("Здравствуйте, Анна!")
    }

    private fun answer(q: Question, right: Boolean) { wait(q.prompt); if (q.isChoice) tap(if (right) q.answers.first() else q.options.first { it !in q.answers }) else ui.onNode(hasSetTextAction()).performTextInput(if (right) q.answers.first() else "zzz"); tap("Проверить") }
}
