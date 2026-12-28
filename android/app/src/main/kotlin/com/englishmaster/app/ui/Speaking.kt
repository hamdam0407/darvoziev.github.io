package com.englishmaster.app.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import com.englishmaster.app.Container
import com.englishmaster.app.ai.AiStatus
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.first

@Composable
fun SpeakingScreen(back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val best = best(); val ai by c.ai.status.collectAsStateWithLifecycle()
    Screen("Speaking", back) {
        ItemRow("🗣️", "Произношение", "Читайте фразы вслух: приложение покажет, какие слова прозвучали непонятно", { go("drill") })
        ItemRow("💭", "Ответы на вопросы", "Говорите свободно и получите разбор речи", { go("topics") })
        H("Диалоги"); Muted(if (ai is AiStatus.Online) "Собеседник — ИИ-модель: он отвечает на ваши слова и исправляет ошибки." else "Сейчас диалоги идут по сценарию. С подключённой ИИ-моделью собеседник будет отвечать свободно.")
        c.content.speaking.scenarios.forEach { s -> val b = best[s.id]; ItemRow(s.icon, s.titleRu, s.title + (b?.let { " · $it %" } ?: ""), { go("dialog/${s.id}") }, (b ?: 0) >= 60) { LevelChip(s.level) } }
    }
}

@Composable
fun MarkedText(words: List<MarkedWord>) { val cs = MaterialTheme.colorScheme
    Text(buildAnnotatedString { words.forEach { w -> withStyle(when (w.state) { WordMark.OK -> SpanStyle(color = cs.tertiary); WordMark.UNCLEAR -> SpanStyle(color = cs.secondary, fontWeight = FontWeight.SemiBold); WordMark.WRONG -> SpanStyle(color = cs.error, fontWeight = FontWeight.SemiBold, textDecoration = TextDecoration.Underline); WordMark.MISSING -> SpanStyle(color = cs.outline, textDecoration = TextDecoration.LineThrough) }) { append(w.word) }; append(" ") } }, style = MaterialTheme.typography.titleLarge)
    Text("Цвета: зелёный — понятно, жёлтый — нечётко, красный с чертой — услышано другое слово, зачёркнуто — не расслышано.", style = MaterialTheme.typography.bodySmall, color = cs.onSurfaceVariant) }

@Composable private fun MyVoice() { val c = LocalContainer.current; val f = c.mic.lastWav; if (f != null) TextButton({ c.speaker.playFile(f, "me") }) { Icon(Icons.Default.PlayArrow, null); Text("Послушать себя") } }

class DrillVm(private val c: Container) : ViewModel() {
    var items by mutableStateOf<List<Drill>>(emptyList()); var i by mutableIntStateOf(0); var review by mutableStateOf<PronunciationReview?>(null); val scores = mutableStateMapOf<Int, Int>(); var finished by mutableStateOf(false)
    init { viewModelScope.launch { val lv = c.repo.latest()?.level(Skill.SPEAKING) ?: Level.A0; val d = c.content.speaking.drills
        items = (d.filter { it.level == lv }.shuffled().take(3) + d.filter { it.level == lv.next() && lv != Level.C2 }.shuffled().take(2)).ifEmpty { d.take(5) } } }
    fun heard(r: SpeechResult) { val p = c.speaking.readAloud(items[i].en, r); review = p; scores[i] = maxOf(scores[i] ?: 0, p.score) }
    fun next() { review = null; if (i < items.lastIndex) i++ else { finished = true; val avg = scores.values.average().toInt(); c.scope.launch { c.repo.complete("drill", Skill.SPEAKING, avg); c.repo.taskDone(TaskKind.SPEAKING_DRILL) } } }
}

@Composable
fun DrillScreen(back: () -> Unit) {
    val m = vm("drill") { DrillVm(it) }
    Screen("Произношение", back) {
        if (m.items.isEmpty()) return@Screen Loading()
        if (m.finished) { ResultPanel(m.scores.values.average().toInt(), "Понятность речи", "Средний результат по ${m.items.size} фразам. Оценка показывает, насколько хорошо речь поняла программа."); Button(back, Modifier.fillMaxWidth()) { Text("Готово") }; return@Screen }
        val d = m.items[m.i]; Bar(m.i / m.items.size.toFloat()); Muted("Фраза ${m.i + 1} из ${m.items.size}. Послушайте, затем прочитайте вслух.")
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) { Row { TapText(d.en, Modifier.weight(1f), MaterialTheme.typography.titleLarge); SpeakButton(d.en) }; Muted(d.ru); Row(verticalAlignment = Alignment.CenterVertically) { Muted("Медленно"); SpeakButton(d.en, 0.7f) } }
        SpeakerError(); MicButton(maxSeconds = 30) { m.heard(it) }
        m.review?.let { r -> Panel { Score("Понятность", r.score); MarkedText(r.words); if (r.wpm > 0) Muted("Темп: ${r.wpm} слов в минуту"); r.comments.forEach { Text("• $it", style = MaterialTheme.typography.bodyMedium) }; MyVoice() }
            Button(m::next, Modifier.fillMaxWidth().height(52.dp)) { Text(if (m.i < m.items.lastIndex) "Следующая фраза" else "Завершить") } }
    }
}

@Composable
fun SpeechReview(r: SpeakingReview) = Panel {
    Text("Вы сказали: «${r.transcript.ifBlank { "…" }}»", style = MaterialTheme.typography.bodyLarge)
    if (r.scorable) { Score("Понятность", r.clarity); Score("Грамматика", r.grammar); Score("Беглость", r.fluency); Score("Полнота ответа", r.task) }
    if (r.issues.isNotEmpty()) { Issues("", r.issues); Text("Лучше так: ${r.corrected}", style = MaterialTheme.typography.bodyLarge, color = okColor) }
    r.comments.forEach { Text("• $it", style = MaterialTheme.typography.bodyMedium) }; MyVoice()
}

@Composable
fun OpenTalkScreen(back: () -> Unit) {
    val c = LocalContainer.current; val scope = rememberCoroutineScope(); var q by remember { mutableStateOf<OpenQuestion?>(null) }; var r by remember { mutableStateOf<SpeakingReview?>(null) }
    fun pick(lv: Level) { r = null; q = c.content.speaking.questions.filter { it.level.ordinal in lv.ordinal..lv.ordinal + 1 && it != q }.ifEmpty { c.content.speaking.questions }.random() }
    LaunchedEffect(Unit) { if (q == null) pick(maxOf(c.repo.latest()?.level(Skill.SPEAKING) ?: Level.A1, Level.A1)) }
    Screen("Ответы на вопросы", back) {
        val x = q ?: return@Screen Loading()
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) { LevelChip(x.level); Row { TapText(x.en, Modifier.weight(1f), MaterialTheme.typography.titleLarge); SpeakButton(x.en) }; Muted(x.ru) }
        SpeakerError(); Muted("Постарайтесь сказать не меньше ${x.minWords} слов.")
        MicButton { s -> val v = c.speaking.freeSpeech(s, x.level, x.minWords); r = v; if (v.scorable) scope.launch { c.repo.complete("talk", Skill.SPEAKING, v.overall, v.transcript); c.repo.logIssues(Skill.SPEAKING, "speaking", v.issues); c.repo.addXp(Xp.TASK_DONE / 2) } }
        r?.let { SpeechReview(it) }
        OutlinedButton({ pick(x.level) }, Modifier.fillMaxWidth()) { Text("Другой вопрос") }
    }
}

data class Line(val mine: Boolean, val text: String, val review: SpeakingReview? = null)

class DialogVm(private val c: Container, val s: Scenario) : ViewModel() {
    val lines = mutableStateListOf<Line>(); var turn by mutableIntStateOf(0); var busy by mutableStateOf(false); var finished by mutableStateOf(false); var error by mutableStateOf<String?>(null); var hint by mutableStateOf(false)
    /** Режим выбирается в начале и не меняется посреди диалога, кроме перехода на сценарий при потере связи. */
    var live by mutableStateOf(c.ai.status.value.let { it is AiStatus.Online && it.info.model.isNotEmpty() }); private set
    private val maxLive = 8
    init { say(s.turns[0].ai) }
    val task get() = s.turns.getOrNull(turn)
    private fun say(t: String) { lines += Line(false, t); c.speaker.say(t.lines().filterNot { it.startsWith("✏️") }.joinToString(" ").trim(), key = t) }

    fun heard(r: SpeechResult) {
        val t = task; hint = false; error = null
        val v = c.speaking.freeSpeech(r, s.level, (t?.samples?.minOf { it.split(' ').size } ?: 6).coerceIn(2, 12), if (live) emptyList() else t?.keywords.orEmpty())
        if (!v.scorable && r.text.isBlank()) { error = "Не расслышал. Попробуйте ещё раз."; return }
        lines += Line(true, r.text, v); c.scope.launch { c.repo.logIssues(Skill.SPEAKING, "speaking", v.issues) }
        turn++
        if (turn >= if (live) maxLive else s.turns.size) return end()
        if (live) liveReply() else say(s.turns[turn].ai)
    }

    private fun liveReply() { busy = true; viewModelScope.launch {
        try { val sb = StringBuilder(); val lv = c.repo.latest()?.overall ?: s.level
            c.ai.chat(c.settings.flow.first(), Prompts.scenario(s, lv), lines.map { ChatMessage(if (it.mine) "user" else "assistant", it.text) }).collect { sb.append(it) }
            say(sb.toString().trim().ifEmpty { throw IllegalStateException("Модель вернула пустой ответ") })
        } catch (e: CancellationException) { throw e } catch (e: Exception) { live = false; error = "${e.message} Продолжаем по сценарию."; if (turn < s.turns.size) say(s.turns[turn].ai) else end() } finally { busy = false } } }

    fun end() { if (finished) return; finished = true; c.speaker.stop(); val sc = score; if (lines.any { it.mine }) c.scope.launch { c.repo.complete(s.id, Skill.SPEAKING, sc, lines.joinToString("\n") { (if (it.mine) "Я: " else "— ") + it.text }); c.repo.taskDone(TaskKind.SPEAKING_DIALOG, s.id) } }
    val score get() = lines.mapNotNull { it.review }.filter { it.scorable }.map { it.overall }.let { if (it.isEmpty()) 0 else it.average().toInt() }
}

@Composable
fun DialogScreen(id: String, back: () -> Unit) {
    val c = LocalContainer.current; val s = c.content.speaking.scenarios.first { it.id == id }; val m = vm("dialog$id") { DialogVm(it, s) }
    Screen("${s.icon} ${s.titleRu}", back, { LevelChip(s.level, Modifier.padding(end = 16.dp)) }) {
        if (m.finished) {
            ResultPanel(m.score, "Диалог завершён", "Ниже — разбор ваших реплик."); m.lines.filter { it.mine }.forEach { l -> l.review?.let { SpeechReview(it) } }
            if (!m.live) { H("Образцы ответов"); Panel { s.turns.forEach { t -> Muted(t.ai); Row(verticalAlignment = Alignment.CenterVertically) { TapText(t.samples.first(), Modifier.weight(1f)); SpeakButton(t.samples.first()) } } } }
            Button(back, Modifier.fillMaxWidth()) { Text("Готово") }; return@Screen
        }
        Muted(if (m.live) "Живой диалог с ИИ-моделью" else "Диалог по сценарию: ${m.turn + 1} из ${s.turns.size}")
        m.lines.forEach { l -> Bubble(l.mine, l.text) { if (!l.mine) SpeakButton(l.text) }; l.review?.issues?.takeIf { it.isNotEmpty() }?.let { i -> Panel { Issues("", i) } } }
        SpeakerError(); m.error?.let { Notice(it) }
        if (m.busy) LinearProgressIndicator(Modifier.fillMaxWidth())
        if (!m.live) m.task?.let { t -> Panel(color = MaterialTheme.colorScheme.secondaryContainer) { Text(t.task, color = MaterialTheme.colorScheme.onSecondaryContainer, style = MaterialTheme.typography.bodyLarge); if (m.hint) t.samples.forEach { Text("«$it»", color = MaterialTheme.colorScheme.onSecondaryContainer) } else TextButton({ m.hint = true }, contentPadding = PaddingValues(0.dp)) { Text("Подсказать ответ") } } }
        MicButton(enabled = !m.busy, maxSeconds = 60) { m.heard(it) }
        if (m.lines.any { it.mine }) TextButton(m::end, Modifier.fillMaxWidth()) { Text("Закончить диалог") }
    }
}

@Composable
fun Bubble(mine: Boolean, text: String, trailing: @Composable () -> Unit = {}) = Box(Modifier.fillMaxWidth(), if (mine) Alignment.CenterEnd else Alignment.CenterStart) {
    Surface(Modifier.widthIn(max = 560.dp).padding(start = if (mine) 40.dp else 0.dp, end = if (mine) 0.dp else 24.dp), shape = MaterialTheme.shapes.medium, color = if (mine) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainer) {
        Row(Modifier.padding(start = 14.dp, top = 10.dp, bottom = 10.dp, end = if (mine) 14.dp else 4.dp), verticalAlignment = Alignment.CenterVertically) { TapText(text, Modifier.weight(1f, fill = false)); trailing() } }
}
