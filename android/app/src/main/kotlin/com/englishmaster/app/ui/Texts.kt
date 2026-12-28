package com.englishmaster.app.ui

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.englishmaster.app.Container
import com.englishmaster.app.data.Completion
import com.englishmaster.app.ai.AiStatus
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Composable fun best(): Map<String, Int> { val c = LocalContainer.current; val l by c.repo.dao.completions().collectAsStateWithLifecycle(emptyList<Completion>()); return remember(l) { l.groupBy { it.refId }.mapValues { e -> e.value.maxOf { it.score } } } }

/** Уровень навыка подсказывает, какие материалы подходят сейчас. */
@Composable
private fun <T> Library(title: String, skill: Skill, items: List<T>, level: (T) -> Level, id: (T) -> String, name: (T) -> String, sub: (T) -> String, back: () -> Unit, open: (String) -> Unit) {
    val c = LocalContainer.current; val best = best(); val reports by c.repo.reports.collectAsStateWithLifecycle(emptyList()); val lv = reports.lastOrNull()?.level(skill)
    Screen(title, back) {
        lv?.let { Muted("Ваш уровень: $it. Лучше всего подойдут материалы $it и ${it.next()}.") }
        Level.entries.forEach { l -> val part = items.filter { level(it) == l }; if (part.isNotEmpty()) { H("$l · ${l.titleRu}"); part.forEach { t -> val b = best[id(t)]; ItemRow(skill.icon, name(t), sub(t) + (b?.let { " · $it %" } ?: ""), { open(id(t)) }, (b ?: 0) >= 60) } } }
    }
}

@Composable fun ReadingListScreen(back: () -> Unit, go: (String) -> Unit) = Library("Reading", Skill.READING, LocalContainer.current.content.reading, { it.level }, { it.id }, { it.title }, { "${it.kind} · ${it.wordCount} слов" }, back) { go("reading/$it") }
@Composable fun ListeningListScreen(back: () -> Unit, go: (String) -> Unit) = Library("Listening", Skill.LISTENING, LocalContainer.current.content.listening, { it.level }, { it.id }, { it.title }, { it.kind }, back) { go("listening/$it") }
@Composable fun WritingListScreen(back: () -> Unit, go: (String) -> Unit) = Library("Writing", Skill.WRITING, LocalContainer.current.content.writing, { it.level }, { it.id }, { it.titleRu }, { "от ${it.minWords} слов" }, back) { go("writing/$it") }

@Composable
fun ReadingScreen(id: String, back: () -> Unit) {
    val c = LocalContainer.current; val t = c.content.reading.first { it.id == id }; val scope = rememberCoroutineScope(); var quiz by rememberSaveable { mutableStateOf(false) }
    val m = vm("read$id") { QuizVm(QuizState(t.questions.map { QuizItem(it, Skill.READING, null) })) }
    LaunchedEffect(m.state.finished) { if (m.state.finished && !m.saved) { m.saved = true; c.repo.complete(id, Skill.READING, m.state.score); c.repo.taskDone(TaskKind.READING, id) } }
    Screen(t.title, back, { LevelChip(t.level, Modifier.padding(end = 16.dp)) }) {
        if (m.state.finished) { ResultPanel(m.state.score, if (m.state.score >= 75) "Текст понят хорошо" else "Прочитайте текст ещё раз", "Верных ответов: ${m.state.right} из ${m.state.items.size}."); Button(back, Modifier.fillMaxWidth()) { Text("Готово") }; return@Screen }
        Muted("${t.titleRu} · ${t.kind}. Нажмите на любое слово, чтобы увидеть перевод.")
        Panel { Column(verticalArrangement = Arrangement.spacedBy(12.dp)) { t.paragraphs.forEach { TapText(it) } } }
        val now by c.speaker.playing.collectAsStateWithLifecycle()
        OutlinedButton({ if (now == id) c.speaker.stop() else c.speaker.play(t.paragraphs, if (t.level <= Level.A2) 0.85f else 1f, id) }, Modifier.fillMaxWidth()) { Icon(if (now == id) Icons.Default.Stop else Icons.Default.PlayArrow, null); Spacer(Modifier.width(8.dp)); Text(if (now == id) "Остановить" else "Послушать текст") }
        SpeakerError()
        H("Сложные выражения"); Panel { t.glossary.forEach { Text("${it.en} — ${it.ru}", style = MaterialTheme.typography.bodyMedium) } }
        if (!quiz) Button({ quiz = true }, Modifier.fillMaxWidth().height(52.dp)) { Text("Ответить на вопросы") } else { H("Вопросы"); Quiz(m.state) { i, g, ok -> scope.launch { c.repo.answer(i.skill, "reading", null, i.q, g, ok) } } }
    }
}

@Composable
fun ListeningScreen(id: String, back: () -> Unit) {
    val c = LocalContainer.current; val t = c.content.listening.first { it.id == id }; val scope = rememberCoroutineScope()
    val m = vm("listen$id") { QuizVm(QuizState(t.questions.map { QuizItem(it, Skill.LISTENING, null) })) }
    // для начинающих запись медленнее, дальше скорость растёт до естественной
    var rate by rememberSaveable { mutableFloatStateOf(when (t.level) { Level.A0 -> 0.8f; Level.A1 -> 0.85f; Level.A2 -> 0.95f; else -> 1f }) }
    var plays by rememberSaveable { mutableIntStateOf(0) }; var text by rememberSaveable { mutableStateOf(false) }; var line by remember { mutableIntStateOf(-1) }; val now by c.speaker.playing.collectAsStateWithLifecycle()
    LaunchedEffect(m.state.finished) { if (m.state.finished && !m.saved) { m.saved = true; text = true; c.repo.complete(id, Skill.LISTENING, m.state.score); c.repo.taskDone(TaskKind.LISTENING, id) } }
    Screen(t.title, back, { LevelChip(t.level, Modifier.padding(end = 16.dp)) }) {
        Muted("${t.titleRu} · ${t.kind}")
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                FilledIconButton({ if (now == id) c.speaker.stop() else { plays++; c.speaker.play(t.lines.map { it.text }, rate, id, t.lines.map { it.speaker }, { line = it }, { line = -1 }) } }, Modifier.size(64.dp)) { Icon(if (now == id) Icons.Default.Stop else Icons.Default.PlayArrow, if (now == id) "Остановить" else "Слушать", Modifier.size(34.dp)) }
                Column(Modifier.weight(1f)) { Text(if (now == id) "Реплика ${line + 1} из ${t.lines.size}" else if (plays == 0) "Послушайте запись" else "Прослушано: $plays", style = MaterialTheme.typography.titleMedium); if (now == id) Bar((line + 1) / t.lines.size.toFloat()) }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) { Muted("Скорость"); listOf(0.75f, 1f, 1.2f).forEach { r -> FilterChip(kotlin.math.abs(rate - r) < .06f, { rate = r }, { Text("$r×") }) } }
        }
        SpeakerError()
        if (m.state.finished) { ResultPanel(m.state.score, if (m.state.score >= 75) "Всё понятно" else "Послушайте ещё раз с текстом", "Верных ответов: ${m.state.right} из ${m.state.items.size}.") }
        else if (plays == 0) Muted("Вопросы появятся после первого прослушивания.") else Quiz(m.state) { i, g, ok -> scope.launch { c.repo.answer(i.skill, "listening", null, i.q, g, ok) } }
        if (text) { H("Текст записи"); Panel { t.lines.forEachIndexed { i, l -> Row(verticalAlignment = Alignment.CenterVertically) { TapText((if (t.lines.map { it.speaker }.distinct().size > 1) "— " else "") + l.text, Modifier.weight(1f), if (now == id && i == line) MaterialTheme.typography.titleMedium else MaterialTheme.typography.bodyLarge); SpeakButton(l.text, rate, voice = l.speaker) } } } }
        else if (plays >= 2) TextButton({ text = true }) { Text("Показать текст записи") }
        if (m.state.finished) Button(back, Modifier.fillMaxWidth()) { Text("Готово") }
    }
}

class WritingVm(private val c: Container, val t: WritingTask) : androidx.lifecycle.ViewModel() {
    var text by mutableStateOf(""); var review by mutableStateOf<WritingReview?>(null); var busy by mutableStateOf(false)
    private var job: Job? = null
    fun check() { if (busy) return; busy = true; job = c.scope.launch { try { val src = text; val r = reviewWriting(c, t, src)
        withContext(Dispatchers.Main) { review = r }
        if (r.scorable) { c.repo.complete(t.id, Skill.WRITING, r.overall, src, Json.encodeToString(r)); c.repo.logIssues(Skill.WRITING, "writing", r.issues); if (r.task >= 60) c.repo.taskDone(TaskKind.WRITING, t.id) } } finally { withContext(NonCancellable + Dispatchers.Main) { busy = false } } } }
}

@Composable
fun WritingScreen(id: String, back: () -> Unit) {
    val c = LocalContainer.current; val t = c.content.writing.first { it.id == id }; val m = vm("write$id") { WritingVm(it, t) }; val ai by c.ai.status.collectAsStateWithLifecycle(); var model by rememberSaveable { mutableStateOf(false) }
    Screen(t.titleRu, back, { LevelChip(t.level, Modifier.padding(end = 16.dp)) }) {
        Text(t.task, style = MaterialTheme.typography.titleLarge)
        Panel { Muted("Обратите внимание: ${t.focus}"); Text("Пригодится: ${t.useful.joinToString(", ")}", style = MaterialTheme.typography.bodyMedium) }
        val n = Regex("[A-Za-z][A-Za-z']*").findAll(m.text).count(); val r = m.review
        if (r == null) {
            OutlinedTextField(m.text, { m.text = it }, Modifier.fillMaxWidth().heightIn(min = 220.dp), readOnly = m.busy, label = { Text("Ваш текст на английском") }, supportingText = { Text("$n / ${t.minWords} слов") }, keyboardOptions = KeyboardOptions(autoCorrectEnabled = false, capitalization = KeyboardCapitalization.Sentences))
            Button(m::check, Modifier.fillMaxWidth().height(52.dp), enabled = n >= 4 && !m.busy) { if (m.busy) CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 2.dp) else Text("Проверить") }
            Muted(if (ai is AiStatus.Online) if (m.busy) "ИИ-модель читает текст. На домашнем компьютере это может занять до пары минут." else "Проверит ИИ-модель на вашем компьютере." else "Проверка по правилам: находит типичные ошибки. Для полного разбора подключите ИИ-модель в настройках.")
        } else {
            if (r.scorable) { ResultPanel(r.overall, if (r.passed) "Уровень ${t.level} подтверждён в этом тексте" else "Есть над чем поработать", if (r.byAi) "Проверено ИИ-моделью" else "Проверено по правилам, без ИИ")
                Panel { Score("Грамматика", r.grammar); Score("Лексика", r.vocabulary); Score("Структура", r.structure); Score("Объём и задание", r.task) } }
            if (r.issues.isNotEmpty()) { H("Ошибки"); Panel { Issues(m.text, r.issues) } }
            if (r.corrected != m.text && r.scorable) { H("Исправленный вариант"); Panel(color = MaterialTheme.colorScheme.tertiaryContainer) { Text(r.corrected, style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onTertiaryContainer) } }
            if (r.comments.isNotEmpty()) { H("Советы"); Panel { r.comments.forEach { Text("• $it", style = MaterialTheme.typography.bodyMedium) } } }
            if (model) { H("Образец"); Panel { TapText(t.model) } } else TextButton({ model = true }) { Text("Показать образец") }
            Button({ m.review = null }, Modifier.fillMaxWidth().height(52.dp)) { Text("Исправить текст и проверить снова") }; OutlinedButton(back, Modifier.fillMaxWidth()) { Text("Готово") }
        }
    }
}

@Composable fun Score(t: String, v: Int) = Column(Modifier.padding(vertical = 4.dp), Arrangement.spacedBy(4.dp)) { Row { Text(t, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium); Text("$v", style = MaterialTheme.typography.labelLarge) }; Bar(v / 100f) }
