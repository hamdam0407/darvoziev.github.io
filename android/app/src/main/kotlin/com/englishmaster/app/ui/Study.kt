package com.englishmaster.app.ui

import androidx.compose.animation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import com.englishmaster.app.Container
import com.englishmaster.app.data.*
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlin.random.Random

// ==================== Грамматика ====================
@Composable
fun GrammarScreen(back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val tp by c.repo.dao.topics().collectAsStateWithLifecycle(emptyList()); val by = tp.associateBy { it.topicId }
    val reports by c.repo.reports.collectAsStateWithLifecycle(emptyList()); val weak = reports.lastOrNull()?.results?.flatMap { it.weakTopics }.orEmpty().toSet()
    Screen("Grammar", back) {
        Muted("Сдано тем: ${tp.count { it.passed }} из ${c.content.grammar.size}"); Bar(tp.count { it.passed } / c.content.grammar.size.toFloat())
        Level.entries.forEach { l ->
            H("$l · ${l.titleRu}")
            c.content.grammar.filter { it.level == l }.forEach { t -> val p = by[t.id]
                ItemRow(if (t.id in weak && p?.passed != true) "❗" else "📐", t.title, t.titleRu + when { p?.passed == true -> " · тест ${p.bestScore} %"; (p?.attempts ?: 0) > 0 -> " · тест ${p!!.bestScore} %, нужно 75 %"; p?.lessonDone == true -> " · урок пройден, сдайте тест"; else -> "" }, { go("topic/${t.id}") }, p?.passed == true) }
        }
    }
}

class QuizVm(val state: QuizState) : ViewModel() { var saved = false; var passed by mutableStateOf<Boolean?>(null) }

@Composable
fun TopicScreen(id: String, back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val t = c.content.topic(id) ?: return Screen("Тема не найдена", back) {}; val scope = rememberCoroutineScope()
    val m = vm("topic$id") { QuizVm(QuizState(t.exercises.map { QuizItem(it, Skill.GRAMMAR, id) })) }; var practice by remember { mutableStateOf(m.state.index > 0 || m.state.checked != null) }
    LaunchedEffect(m.state.finished) { if (m.state.finished && !m.saved) { m.saved = true; c.repo.lessonDone(id); c.repo.taskDone(TaskKind.GRAMMAR_LESSON, id) } }
    Screen(t.title, back, { LevelChip(t.level, Modifier.padding(end = 16.dp)) }) {
        when {
            m.state.finished -> { ResultPanel(m.state.score, "Урок пройден", "Верных ответов: ${m.state.right} из ${m.state.items.size}. Теперь сдайте тест: он закрепит тему."); Button({ go("quiz/topic/$id") }, Modifier.fillMaxWidth().height(52.dp)) { Text("Перейти к тесту") }; OutlinedButton(back, Modifier.fillMaxWidth()) { Text("Позже") } }
            practice -> { H("Упражнения"); Quiz(m.state) { i, g, ok -> scope.launch { c.repo.answer(i.skill, "exercise", i.topicId, i.q, g, ok) } } }
            else -> {
                Text(t.titleRu, style = MaterialTheme.typography.headlineSmall); t.explanation.forEach { Text(ipa(it), style = MaterialTheme.typography.bodyLarge) }
                H("Правила"); Panel(color = MaterialTheme.colorScheme.surfaceContainer) { t.rules.forEach { Text(ipa("• $it"), style = MaterialTheme.typography.bodyLarge) } }
                H("Примеры"); t.examples.forEach { e -> Panel { Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { TapText(e.en); Muted(e.ru) }; SpeakButton(e.en) } } }
                SpeakerError()
                Button({ practice = true }, Modifier.fillMaxWidth().height(52.dp)) { Text("К упражнениям") }
            }
        }
    }
}

/** Тест темы, контрольная за неделю или работа над ошибками. */
@Composable
fun QuizScreen(kind: String, ref: String, back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val title = when (kind) { "topic" -> "Тест: ${c.content.topic(ref)?.title}"; "mistakes" -> "Работа над ошибками"; else -> "Контрольная за неделю" }
    val items = load(kind, ref) { withContext(Dispatchers.Default) { quizItems(c, kind, ref) } }
    Screen(title, back) {
        if (items == null) return@Screen Loading()
        if (items.isEmpty()) { ResultPanel(100, "Ошибок нет", "Неисправленных ошибок сейчас нет. Возвращайтесь после новых занятий."); LaunchedEffect(Unit) { c.repo.taskDone(TaskKind.MISTAKES) }; return@Screen }
        val m = vm("quiz$kind$ref") { QuizVm(QuizState(items)) }; val scope = rememberCoroutineScope()
        LaunchedEffect(m.state.finished) {
            if (m.state.finished && !m.saved) { m.saved = true
                m.passed = when (kind) { "topic" -> c.repo.testDone(ref, m.state.score).also { if (it) c.repo.taskDone(TaskKind.GRAMMAR_TEST, ref) }; "mistakes" -> { c.repo.taskDone(TaskKind.MISTAKES); true }; else -> { c.repo.taskDone(TaskKind.CHECKPOINT); c.repo.replan(); m.state.score >= 75 } }
            }
        }
        if (!m.state.finished) Quiz(m.state) { i, g, ok -> scope.launch { c.repo.answer(i.skill, kind, i.topicId, i.q, g, ok) } }
        else {
            ResultPanel(m.state.score, when { kind == "topic" && m.passed == false -> "Тема пока не сдана"; kind == "topic" -> "Тема сдана"; m.state.score >= 75 -> "Хороший результат"; else -> "Есть что повторить" },
                if (kind == "topic" && m.passed == false) "Нужно 75 %. Тема добавлена в план для повторения." else "Верных ответов: ${m.state.right} из ${m.state.items.size}.")
            if (kind == "topic" && m.passed == false) Button({ go("topic/$ref") }, Modifier.fillMaxWidth()) { Text("Повторить урок") }
            OutlinedButton(back, Modifier.fillMaxWidth()) { Text("Готово") }
        }
    }
}

suspend fun quizItems(c: Container, kind: String, ref: String): List<QuizItem> = when (kind) {
    "topic" -> c.content.topic(ref)!!.test.shuffled().map { QuizItem(it, Skill.GRAMMAR, ref) }
    "mistakes" -> {
        val all = c.content.grammar.flatMap { t -> (t.exercises + t.test).map { QuizItem(it, Skill.GRAMMAR, t.id) } }.associateBy { it.q.id } + c.content.reading.flatMap { it.questions }.map { QuizItem(it, Skill.READING, null) }.associateBy { it.q.id } + c.content.listening.flatMap { it.questions }.map { QuizItem(it, Skill.LISTENING, null) }.associateBy { it.q.id }
        c.repo.dao.mistakes(100).distinctBy { it.questionId }.mapNotNull { a -> all[a.questionId]
            ?: if (a.questionId.startsWith("path:")) QuizItem(Question(a.questionId, a.prompt, "input", emptyList(), listOf(a.expected), a.explanation), a.skill, a.topicId) else null
            ?: if (a.expected.isNotBlank() && a.skill in setOf(Skill.WRITING, Skill.SPEAKING)) QuizItem(Question(a.questionId, a.prompt, "input", emptyList(), listOf(a.expected), a.explanation), a.skill, a.topicId)
            else if (a.questionId.startsWith("wq_")) c.content.word(a.questionId.removePrefix("wq_").replace(Regex("_\\d$"), ""))?.let { QuizItem(WordQuiz.make(it, c.content.words, a.questionId.last().digitToInt(), Random.Default).copy(id = a.questionId), Skill.VOCABULARY, null) } else null }.take(15)
    }
    else -> {
        val i = c.repo.planInput(); val week = c.repo.dao.planRange(c.repo.today - 7, c.repo.today + 1).filter { it.kind == TaskKind.GRAMMAR_LESSON || it.kind == TaskKind.GRAMMAR_TEST }.map { it.refId }
        val topics = (week + i.weakTopics).distinct().mapNotNull { c.content.topic(it) }.ifEmpty { c.content.grammar.take(5) }
        val g = topics.flatMap { t -> (t.test + t.exercises).map { QuizItem(it, Skill.GRAMMAR, t.id) } }.shuffled().distinctBy { it.q.prompt }.take(10)
        val seen = c.repo.dao.allWords().filter { it.active }.mapNotNull { c.content.word(it.wordId) }.filter { it.curated }.shuffled().take(8)
        g + seen.mapIndexed { n, w -> QuizItem(WordQuiz.make(w, c.content.words, n % 3, Random.Default), Skill.VOCABULARY, null) }
    }
}

// ==================== Словарь ====================
@Composable
fun VocabularyScreen(back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val all by c.repo.dao.words().collectAsStateWithLifecycle(emptyList()); val today = c.repo.today; val scope = rememberCoroutineScope()
    var tab by remember { mutableIntStateOf(0) }; val per = load(all.size) { c.repo.newPerDay() }
    val act = all.filter { it.active }
    Screen("Vocabulary", back, { IconButton({ go("dictionary") }) { Icon(Icons.Default.Search, "Словарь") } }) {
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) {
            Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween) { Num(act.size, "изучается"); Num(act.count { it.srs().learned }, "выучено"); Num(act.count { it.due <= today }, "повторить") }
            Button({ go("cards") }, Modifier.fillMaxWidth().padding(top = 8.dp).height(52.dp)) { Text("Начать занятие") }
            per?.let { Muted("Новых слов в день: $it. Число зависит от времени занятий.") }
        }
        ItemRow("🔎", "Словарь", "43 тысячи статей, работает без интернета", { go("dictionary") })
        PrimaryTabRow(tab) { listOf("Избранные", "Сложные", "Все мои").forEachIndexed { i, t -> Tab(tab == i, { tab = i }, text = { Text(t) }) } }
        val list = when (tab) { 0 -> all.filter { it.favorite }; 1 -> act.filter { it.srs().hard }; else -> act }.mapNotNull { c.repo.card(it) }.sortedBy { it.id }
        if (list.isEmpty()) Muted(listOf("Нажмите на звёздочку в карточке или добавьте слово из словаря.", "Сюда попадают слова, которые вы забыли несколько раз.", "Начните занятие, и слова появятся здесь.")[tab])
        list.take(150).forEach { WordRow(it) { scope.launch { c.repo.toggleFavorite(it.id) } } }
        if (list.size > 150) Muted("Показаны первые 150 из ${list.size}.")
    }
}

@Composable private fun Num(n: Int, t: String) = Column(horizontalAlignment = Alignment.CenterHorizontally) { Text("$n", style = MaterialTheme.typography.headlineSmall); Muted(t) }

@Composable
private fun WordRow(k: Card, onFav: () -> Unit) { var open by remember(k.id) { mutableStateOf(false) }
    Panel(onClick = { open = !open }) {
        Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { Text(k.id, style = MaterialTheme.typography.titleMedium); Muted(k.ru) }; SpeakButton(k.id); FavButton(k.progress.favorite, onFav) }
        if (open) { WordDetails(k); Muted(if (k.progress.active) "Следующее повторение: ${dateRu(k.progress.due)}" else "Ещё не изучалось") }
    } }

@Composable private fun FavButton(on: Boolean, f: () -> Unit) = IconButton(f) { Icon(if (on) Icons.Default.Star else Icons.Default.StarBorder, if (on) "Убрать из избранного" else "В избранное", tint = MaterialTheme.colorScheme.secondary) }

@Composable
fun WordDetails(k: Card) {
    if (k.ipa.isNotBlank()) Muted("[${k.ipa}]" + (k.word?.let { " · ${it.posRu} · ${it.level}" } ?: ""))
    k.word?.let { w ->
        Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { TapText(w.example); if (w.exampleRu.isNotEmpty()) Muted(w.exampleRu) }; SpeakButton(w.example) }
        if (w.synonyms.isNotEmpty()) Text("Синонимы: ${w.synonyms.joinToString()}", style = MaterialTheme.typography.bodyMedium)
        if (w.antonyms.isNotEmpty()) Text("Антонимы: ${w.antonyms.joinToString()}", style = MaterialTheme.typography.bodyMedium)
        if (!w.curated) Text("Карточка собрана автоматически из словаря Мюллера и WordNet: пример может показывать другой оттенок значения.", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

class CardsVm(private val c: Container) : ViewModel() {
    var queue by mutableStateOf<List<Card>?>(null); var revealed by mutableStateOf(false); var done by mutableIntStateOf(0); var total by mutableIntStateOf(0); var again by mutableIntStateOf(0); private var saved = false
    init { viewModelScope.launch(Dispatchers.Default) { val q = c.repo.session(); withContext(Dispatchers.Main) { total = q.size; queue = q } } }
    fun grade(g: Grade) { val q = queue ?: return; val k = q.firstOrNull() ?: return; revealed = false
        // забытое слово вернётся в конце этого же занятия
        queue = if (g == Grade.AGAIN) { again++; q.drop(1) + k } else { done++; q.drop(1) }
        c.scope.launch { c.repo.review(k, g); if (queue!!.isEmpty() && !saved) { saved = true; c.repo.taskDone(TaskKind.VOCAB) } } }
    fun favorite() { val k = queue?.firstOrNull() ?: return; queue = listOf(k.copy(progress = k.progress.copy(favorite = !k.progress.favorite))) + queue!!.drop(1); c.scope.launch { c.repo.toggleFavorite(k.id) } }
}

@Composable
fun CardsScreen(back: () -> Unit) {
    val m = vm("cards") { CardsVm(it) }; val c = LocalContainer.current
    Screen("Карточки", back) {
        val q = m.queue ?: return@Screen Loading()
        if (m.total == 0) { ResultPanel(100, "На сегодня всё", "Новые слова откроются завтра, а повторения — по расписанию."); return@Screen }
        if (q.isEmpty()) { ResultPanel(100, "Занятие окончено", "Повторено слов: ${m.done}. Забытых: ${m.again}."); Button(back, Modifier.fillMaxWidth()) { Text("Готово") }; return@Screen }
        val k = q.first(); val reverse = k.progress.reps >= 2 && k.progress.reps % 2 == 0
        Bar(m.done / m.total.toFloat()); Muted("Осталось: ${q.size}")
        AnimatedContent(k.id to m.done + m.again, transitionSpec = { (slideInHorizontally { it / 3 } + fadeIn()) togetherWith (slideOutHorizontally { -it / 3 } + fadeOut()) }, label = "card") { (id, _) ->
            val x = if (id == k.id) k else return@AnimatedContent
            Panel(Modifier.heightIn(min = 280.dp), color = MaterialTheme.colorScheme.surfaceContainer) {
                Row(verticalAlignment = Alignment.CenterVertically) { Text(if (!x.progress.active) "Новое слово" else "Повторение", Modifier.weight(1f), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.secondary); FavButton(x.progress.favorite, m::favorite) }
                Column(Modifier.fillMaxWidth().padding(vertical = 20.dp), Arrangement.spacedBy(6.dp), Alignment.CenterHorizontally) {
                    Text(if (reverse && !m.revealed) x.ru else x.id, style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center)
                    if (!reverse || m.revealed) { if (x.ipa.isNotBlank()) Muted("[${x.ipa}]"); SpeakButton(x.id) }
                }
                if (m.revealed) { Text(x.ru, Modifier.fillMaxWidth(), style = MaterialTheme.typography.titleLarge, textAlign = TextAlign.Center); HorizontalDivider(Modifier.padding(vertical = 8.dp)); WordDetails(x) }
            }
        }
        if (!m.revealed) { Muted(if (reverse) "Вспомните слово по-английски и произнесите вслух" else "Вспомните перевод"); Button({ m.revealed = true; if (reverse) c.speaker.say(k.id) }, Modifier.fillMaxWidth().height(52.dp)) { Text("Показать ответ") } }
        else {
            Muted("Насколько легко вспомнили?")
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(Grade.AGAIN to "Забыл", Grade.HARD to "Трудно", Grade.GOOD to "Хорошо", Grade.EASY to "Легко").forEach { (g, t) ->
                    val days = Srs.review(k.progress.srs(), g, c.repo.today).interval
                    FilledTonalButton({ m.grade(g) }, Modifier.weight(1f).height(62.dp), contentPadding = PaddingValues(4.dp), colors = if (g == Grade.AGAIN) ButtonDefaults.filledTonalButtonColors(MaterialTheme.colorScheme.errorContainer, MaterialTheme.colorScheme.onErrorContainer) else ButtonDefaults.filledTonalButtonColors(MaterialTheme.colorScheme.primaryContainer, MaterialTheme.colorScheme.onPrimaryContainer)) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) { Text(t, maxLines = 1, style = MaterialTheme.typography.labelLarge); Text(if (days == 0) "сейчас" else "$days дн.", style = MaterialTheme.typography.bodySmall) } }
                }
            }
        }
        SpeakerError()
    }
}

@Composable
fun DictionaryScreen(back: () -> Unit) {
    val c = LocalContainer.current; var q by remember { mutableStateOf("") }; var word by remember { mutableStateOf<String?>(null) }
    val res by produceState<List<DictEntry>>(emptyList(), q) { delay(200); val v = withContext(Dispatchers.IO) { c.dictionary.search(q) }; onMain { value = v } }
    Screen("Словарь", back) {
        OutlinedTextField(q, { q = it }, Modifier.fillMaxWidth(), placeholder = { Text("Слово на английском или русском") }, leadingIcon = { Icon(Icons.Default.Search, null) }, trailingIcon = { if (q.isNotEmpty()) IconButton({ q = "" }) { Icon(Icons.Default.Close, "Очистить") } }, singleLine = true)
        if (q.isBlank()) Muted("Нажмите на слово, чтобы увидеть значения и добавить его в карточки.") else if (res.isEmpty()) Muted("Ничего не найдено.")
        res.forEach { e -> Panel(onClick = { word = e.word }) { Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { Text(e.word, style = MaterialTheme.typography.titleMedium); Muted(e.ru.lines().take(2).joinToString("; ")) }; SpeakButton(e.word) } } }
        SpeakerError()
    }
    word?.let { WordSheet(it) { word = null } }
}
