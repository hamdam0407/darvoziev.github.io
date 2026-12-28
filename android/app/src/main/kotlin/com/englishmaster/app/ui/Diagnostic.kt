package com.englishmaster.app.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import com.englishmaster.app.Container
import com.englishmaster.app.ai.AiStatus
import com.englishmaster.app.speech.SpeechInput
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.first
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Composable
fun WelcomeScreen(onStart: () -> Unit) {
    val c = LocalContainer.current
    var name by remember { mutableStateOf("") }; var minutes by remember { mutableIntStateOf(45) }
    Screen("AI English Master") {
        Text("Сначала узнаем ваш настоящий уровень", style = MaterialTheme.typography.headlineMedium)
        Text("Диагностика проверит шесть навыков и найдёт пробелы. По её результатам я составлю личную программу. Обучение начнётся после неё.", style = MaterialTheme.typography.bodyLarge)
        Panel { Skill.entries.forEach { s -> Text("${s.icon}  ${s.titleRu} — ${checkText(s)}", style = MaterialTheme.typography.bodyMedium) } }
        Muted("Время: 15–40 минут, зависит от уровня. Можно прерваться: завершённые разделы сохраняются. Для речи нужен микрофон и тихое место.")
        OutlinedTextField(name, { name = it.take(30) }, Modifier.fillMaxWidth(), label = { Text("Как вас зовут?") }, singleLine = true, keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words))
        H("Сколько минут в день вы готовы заниматься?")
        MinutesPicker(minutes) { minutes = it }
        Button({ c.scope.launch { c.settings.update { it.copy(name = name.trim(), minutes = minutes, welcomeSeen = true) } }; onStart() }, Modifier.fillMaxWidth().height(54.dp)) { Text("Начать диагностику") }
    }
}

private fun checkText(s: Skill) = when (s) { Skill.GRAMMAR -> "вопросы с нарастающей сложностью"; Skill.VOCABULARY -> "значения слов и слова в контексте"; Skill.READING -> "тексты и вопросы к ним"; Skill.LISTENING -> "аудиозаписи и вопросы"; Skill.WRITING -> "короткие тексты от вас"; Skill.SPEAKING -> "запись голоса и ответы вслух" }

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun MinutesPicker(value: Int, onPick: (Int) -> Unit) = FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) { listOf(15, 30, 45, 60, 90, 120).forEach { m -> FilterChip(value == m, { onPick(m) }, { Text("$m мин") }) } }

sealed interface DiagStep {
    data class Intro(val skill: Skill) : DiagStep
    data class Ask(val skill: Skill, val q: Question, val options: List<String>, val n: Int) : DiagStep
    data class Read(val t: ReadingText) : DiagStep
    data class Listen(val t: ListeningItem) : DiagStep
    data class Write(val t: WritingTask) : DiagStep
    data class ReadAloud(val d: Drill) : DiagStep
    data class Talk(val q: OpenQuestion) : DiagStep
    data class Busy(val text: String) : DiagStep
    data object Done : DiagStep
}

class DiagnosticVm(private val c: Container, private val only: Skill?) : ViewModel() {
    private val json = Json { ignoreUnknownKeys = true }
    private val file = java.io.File(c.filesDirFor(), "diagnostic_partial.json")
    private val results = ArrayList<SkillResult>()
    private var avoid = emptySet<String>(); private var usedRefs = emptySet<String>()
    private var grammar: Staircase<Pair<GrammarTopic, Question>>? = null
    private var vocab: Staircase<Question>? = null
    private var reading: PassageLadder<ReadingText>? = null
    private var listening: PassageLadder<ListeningItem>? = null
    private val weak = ArrayList<String>(); private val notes = ArrayList<String>(); private var correct = 0
    private var level = Level.A1; private var confirmed: Level? = null; private var asked = 0; private var usedAi = false
    private var drillOk = false
    private val writingErrors = ArrayList<String>()
    var step by mutableStateOf<DiagStep>(DiagStep.Busy("Готовлю задания…")); private set
    val total = if (only == null) Skill.entries.size else 1
    val doneSkills get() = if (only == null) results.size else 0

    init {
        viewModelScope.launch {
            withContext(Dispatchers.Default) {
                avoid = c.repo.dao.diagnosticQuestions().map { it.removePrefix("wq_").replace(Regex("_\\d$"), "") }.toSet() + c.repo.dao.diagnosticQuestions()
                usedRefs = c.repo.dao.allCompletions().map { it.refId }.toSet()
                if (only == null && file.exists()) runCatching { results += json.decodeFromString<List<SkillResult>>(file.readText()) }
                c.engine
            }
            nextSkill()
        }
    }

    private fun nextSkill() {
        if (only != null) { if (results.isEmpty()) step = DiagStep.Intro(only) else finish(); return }
        val s = Skill.entries.firstOrNull { s -> results.none { it.skill == s } }
        if (s == null) finish() else step = DiagStep.Intro(s)
    }

    fun begin(s: Skill) {
        weak.clear(); notes.clear(); correct = 0; asked = 0; confirmed = Level.A0; usedAi = false; level = Level.A1
        when (s) {
            Skill.GRAMMAR -> { grammar = c.engine.grammarStaircase(avoid); showGrammar() }
            Skill.VOCABULARY -> { vocab = c.engine.vocabularyStaircase(avoid); showVocab() }
            Skill.READING -> { reading = c.engine.readingLadder(usedRefs); step = DiagStep.Read(reading!!.current!!) }
            Skill.LISTENING -> { listening = c.engine.listeningLadder(usedRefs); step = DiagStep.Listen(listening!!.current!!) }
            Skill.WRITING -> showWriting(); Skill.SPEAKING -> showDrill()
        }
    }

    fun skip(s: Skill) = save(SkillResult(s, null, Confidence.LOW, 0, 0, listOf("Навык не проверялся. Пройдите дополнительное задание, чтобы узнать уровень.")))

    private fun save(r: SkillResult) {
        results += r
        if (only == null) { val copy = results.toList(); c.scope.launch(Dispatchers.IO) { file.writeText(json.encodeToString(copy)) } }
        nextSkill()
    }

    // ---- грамматика и слова ----
    private fun showGrammar() { val s = grammar!!; s.current?.let { step = DiagStep.Ask(Skill.GRAMMAR, it.second, it.second.options.shuffled(), s.asked + 1) } ?: save(SkillResult(Skill.GRAMMAR, s.confirmed, if (s.asked >= 8 && !s.borderline) Confidence.HIGH else Confidence.MEDIUM, s.asked, correct, borderline(s.borderline, s.confirmed), weak.distinct())) }
    private fun showVocab() { val s = vocab!!; s.current?.let { step = DiagStep.Ask(Skill.VOCABULARY, it, it.options.shuffled(), s.asked + 1) } ?: save(SkillResult(Skill.VOCABULARY, s.confirmed, if (s.asked >= 8 && !s.borderline) Confidence.HIGH else Confidence.MEDIUM, s.asked, correct, borderline(s.borderline, s.confirmed))) }
    private fun borderline(b: Boolean, l: Level) = if (b && l != Level.C2) listOf("До уровня ${l.next()} не хватило совсем немного.") else emptyList()

    /** null — «Не знаю»: честнее угадывания и считается ошибкой. */
    fun answer(given: String?) {
        val a = step as? DiagStep.Ask ?: return
        val ok = Answers.isCorrect(a.q, given); if (ok) correct++
        val topic = if (a.skill == Skill.GRAMMAR) grammar!!.current!!.first.id else null
        if (!ok && topic != null) weak += topic
        c.scope.launch { c.repo.dao.log(com.englishmaster.app.data.AnswerLog(day = c.repo.today, skill = a.skill, source = "diagnostic", topicId = topic, questionId = a.q.id, prompt = a.q.prompt, given = given ?: "Не знаю", expected = a.q.answers.first(), explanation = a.q.explanation, correct = ok)) }
        if (a.skill == Skill.GRAMMAR) { grammar!!.answer(ok); showGrammar() } else { vocab!!.answer(ok); showVocab() }
    }

    // ---- чтение и аудирование ----
    fun passage(answers: List<Boolean>) {
        val ok = answers.count { it }; correct += ok
        when (step) {
            is DiagStep.Read -> reading!!.run { submit(ok, answers.size); current?.let { step = DiagStep.Read(it) } ?: save(SkillResult(Skill.READING, confirmed, if (asked >= 8) Confidence.HIGH else Confidence.MEDIUM, asked, correct)) }
            is DiagStep.Listen -> listening!!.run { submit(ok, answers.size); current?.let { step = DiagStep.Listen(it) } ?: save(SkillResult(Skill.LISTENING, confirmed, if (asked >= 8) Confidence.HIGH else Confidence.MEDIUM, asked, correct)) }
            else -> {}
        }
    }

    // ---- письмо ----
    private fun showWriting() {
        val pool = c.content.writing.filter { it.level == level && it.kind != "essay" || it.level == level && level >= Level.B2 }
        val t = pool.filter { it.id !in usedRefs }.ifEmpty { pool }.randomOrNull()
        if (t == null) endWriting() else step = DiagStep.Write(t)
    }
    private fun endWriting() = save(SkillResult(Skill.WRITING, if (asked == 0) null else confirmed, if (usedAi) Confidence.MEDIUM else Confidence.LOW, asked, correct,
        buildList { addAll(notes); if (!usedAi) add("Оценка по правилам, без ИИ-модели.") }, weak.distinct()))

    fun submitWriting(text: String) {
        val t = (step as? DiagStep.Write)?.t ?: return
        step = DiagStep.Busy("Проверяю текст…")
        viewModelScope.launch {
            val r = reviewWriting(c, t, text); asked++; if (r.byAi) usedAi = true
            weak += r.issues.mapNotNull { it.topicId }; writingErrors += r.issues.filter { it.kind == "grammar" && it.wrong.isNotBlank() }.take(3).map { "«${it.wrong}» → «${it.suggestion ?: "?"}»" }
            when {
                r.passed && level == Level.B2 && !r.byAi -> { confirmed = Level.B2; correct++; notes += "Уровень C1 и выше по правилам не определяется: подключите ИИ-модель."; endWriting() }
                r.passed && level < Level.C2 -> { confirmed = level; correct++; level = level.next(); showWriting() }
                r.passed -> { confirmed = level; correct++; endWriting() }
                else -> { if (!r.scorable && asked == 1) { notes += "Недостаточно текста для оценки."; asked = 0 } else notes += r.comments.take(2); endWriting() }
            }
        }
    }
    fun stopWriting() { if (asked > 0) notes += "Проверка остановлена на уровне $level: реальный уровень может быть выше."; endWriting() }

    // ---- речь ----
    private fun showDrill() { val d = c.content.speaking.drills.filter { it.level == level }; step = DiagStep.ReadAloud(d.random()) }
    private fun endSpeaking() = save(SkillResult(Skill.SPEAKING, if (asked == 0) null else confirmed, Confidence.LOW, asked, correct, notes.toList() + "Оценка основана на распознавании речи и правилах.", weak.distinct()))

    fun spoke(r: SpeechResult) {
        when (val s = step) {
            is DiagStep.ReadAloud -> {
                val p = c.speaking.readAloud(s.d.en, r)
                if (p.words.none { it.state == WordMark.OK || it.state == WordMark.UNCLEAR }) return retrySpeech()
                drillOk = p.score >= 70; if (!drillOk) notes += "Уровень $level, чтение вслух: понятно ${p.score} % слов."
                step = DiagStep.Talk(c.content.speaking.questions.filter { it.level == level }.random())
            }
            is DiagStep.Talk -> {
                val v = c.speaking.freeSpeech(r, level, s.q.minWords)
                if (!v.scorable) return retrySpeech()
                asked++; weak += v.issues.mapNotNull { it.topicId }
                val ok = v.passed && drillOk; if (ok) { confirmed = level; correct++ } else notes += v.comments.take(2)
                if (ok && level < Level.B2) { level = level.next(); showDrill() } else { if (ok) notes += "Уровень C1 и выше автоматически не определяется."; endSpeaking() }
            }
            else -> {}
        }
    }
    var speechRetry by mutableStateOf(false); private set
    private fun retrySpeech() { speechRetry = true }
    fun clearRetry() { speechRetry = false }
    fun stopSpeaking() = endSpeaking()

    // ---- отчёт ----
    private fun finish() {
        step = DiagStep.Busy("Анализирую ответы и составляю программу…")
        viewModelScope.launch {
            withContext(Dispatchers.Default) {
                val prev = c.repo.latest(); val st = c.repo.stats.first()
                val merged = if (only != null && prev != null) prev.results.filter { it.skill != only } + results else results
                val r = c.engine.report(if (only != null && prev != null) prev.date else c.repo.today, merged.sortedBy { it.skill }, writingErrors.distinct().take(5), st.wordsLearned, st.tasksDone)
                if (only != null) c.repo.amendReport(r) else { c.repo.saveReport(r); c.repo.taskDone(TaskKind.DIAGNOSTIC); file.delete() }
            }
            step = DiagStep.Done
        }
    }
}

fun Container.filesDirFor(): java.io.File = appFilesDir

/** Проверка письма: ИИ-модель, если она доступна, иначе — правила. */
suspend fun reviewWriting(c: Container, t: WritingTask, text: String): WritingReview {
    val local = withContext(Dispatchers.Default) { c.writing.evaluate(text, t.level, t.minWords) }
    if (!local.scorable || c.ai.status.value !is AiStatus.Online) return local
    return try {
        val raw = StringBuilder(); withTimeout(240_000) { c.ai.chat(c.settings.flow.first(), "You are a strict CEFR writing examiner. Output JSON only.", listOf(ChatMessage("user", Prompts.writingReview(t, text))), asJson = true).collect { raw.append(it) } }
        Prompts.parseWriting(raw.toString(), text, local) ?: local
    } catch (e: TimeoutCancellationException) { local } catch (e: CancellationException) { throw e } catch (e: Exception) { local }
}

@Composable
fun DiagnosticScreen(only: Skill?, onExit: (() -> Unit)?, onDone: () -> Unit) {
    val m = vm("diag$only") { DiagnosticVm(it, only) }
    val c = LocalContainer.current; val ai by c.ai.status.collectAsStateWithLifecycle()
    LaunchedEffect(m.step) { if (m.step == DiagStep.Done) onDone() }
    var confirm by remember { mutableStateOf(false) }
    if (onExit != null) BackHandler { confirm = true }
    if (confirm) AlertDialog({ confirm = false }, { TextButton({ onExit!!() }) { Text("Выйти") } }, dismissButton = { TextButton({ confirm = false }) { Text("Остаться") } }, title = { Text("Прервать диагностику?") }, text = { Text("Завершённые разделы сохранятся, а текущий придётся начать заново.") })
    Screen("Диагностика", onExit?.let { { confirm = true } }) {
        if (m.total > 1) { Bar(m.doneSkills / m.total.toFloat()); Muted("Раздел ${(m.doneSkills + 1).coerceAtMost(m.total)} из ${m.total}") }
        when (val s = m.step) {
            is DiagStep.Intro -> {
                Text("${s.skill.icon}  ${s.skill.titleRu}", style = MaterialTheme.typography.headlineMedium)
                Text(introText(s.skill), style = MaterialTheme.typography.bodyLarge)
                if (s.skill == Skill.WRITING && ai !is AiStatus.Online) Notice("ИИ-модель не подключена, поэтому текст проверят правила: они находят типичные ошибки и дают предварительную оценку до B2.")
                Button({ m.begin(s.skill) }, Modifier.fillMaxWidth().height(54.dp)) { Text("Начать") }
                // диагностика обязательна; отложить можно только то, для чего нужны звук или тихое место
                if (s.skill == Skill.SPEAKING || s.skill == Skill.LISTENING) OutlinedButton({ m.skip(s.skill) }, Modifier.fillMaxWidth()) { Text("Сейчас не могу, пропустить") }
            }
            is DiagStep.Ask -> key(s.q.id) {
                var given by remember { mutableStateOf("") }
                Muted("Вопрос ${s.n}. Ошибки учтём в отчёте.")
                QuestionView(s.q, s.options, given, { given = it }, onSubmit = { m.answer(given.trim()) })
                Button({ m.answer(given.trim()) }, Modifier.fillMaxWidth().height(52.dp), enabled = given.isNotBlank()) { Text("Ответить") }
                TextButton({ m.answer(null) }, Modifier.fillMaxWidth()) { Text("Не знаю") }
            }
            is DiagStep.Read -> key(s.t.id) { Text(s.t.title, style = MaterialTheme.typography.headlineSmall); Panel { s.t.paragraphs.forEach { Text(it, style = MaterialTheme.typography.bodyLarge) } }; PassageQuestions(s.t.questions, m::passage) }
            is DiagStep.Listen -> key(s.t.id) {
                var plays by remember { mutableIntStateOf(0) }; val now by c.speaker.playing.collectAsStateWithLifecycle()
                Text("Прослушайте запись", style = MaterialTheme.typography.headlineSmall); Muted("Можно прослушать 2 раза. Сначала прочитайте вопросы.")
                Button({ plays++; c.speaker.play(s.t.lines.map { it.text }, 1f, s.t.id, s.t.lines.map { it.speaker }) }, Modifier.fillMaxWidth().height(54.dp), enabled = plays < 2 && now == null) { Icon(Icons.Default.PlayArrow, null); Spacer(Modifier.width(8.dp)); Text(if (now == s.t.id) "Идёт запись…" else if (plays == 0) "Слушать" else if (plays == 1) "Слушать ещё раз" else "Прослушано 2 раза") }
                SpeakerError()
                PassageQuestions(s.t.questions, m::passage, enabled = plays > 0)
            }
            is DiagStep.Write -> key(s.t.id) {
                var text by remember { mutableStateOf("") }; val n = Regex("[A-Za-z][A-Za-z']*").findAll(text).count()
                Text(s.t.task, style = MaterialTheme.typography.titleLarge); Muted("Не меньше ${s.t.minWords} слов. Пишите сами, без переводчика: иначе программа будет неверной.")
                OutlinedTextField(text, { text = it }, Modifier.fillMaxWidth().heightIn(min = 200.dp), label = { Text("Ваш текст на английском") }, supportingText = { Text("$n / ${s.t.minWords} слов") }, keyboardOptions = KeyboardOptions(autoCorrectEnabled = false, capitalization = KeyboardCapitalization.None))
                Button({ m.submitWriting(text) }, Modifier.fillMaxWidth().height(52.dp), enabled = n >= 3) { Text("Отправить на проверку") }
                TextButton(m::stopWriting, Modifier.fillMaxWidth()) { Text(if (s.t.level == Level.A1) "Не могу написать" else "Закончить раздел") }
            }
            is DiagStep.ReadAloud -> key(s.d.en) {
                Text("Прочитайте вслух", style = MaterialTheme.typography.headlineSmall); Panel { Text(s.d.en, style = MaterialTheme.typography.titleLarge); Muted(s.d.ru) }
                Speech(m)
            }
            is DiagStep.Talk -> key(s.q.en) {
                Text("Ответьте на вопрос по-английски", style = MaterialTheme.typography.headlineSmall)
                Panel { Row { Text(s.q.en, Modifier.weight(1f), style = MaterialTheme.typography.titleLarge); SpeakButton(s.q.en) }; Muted(s.q.ru) }
                Muted("Говорите полными предложениями, примерно ${s.q.minWords} слов или больше."); Speech(m)
            }
            is DiagStep.Busy -> { Loading(); Text(s.text, style = MaterialTheme.typography.titleMedium) }
            DiagStep.Done -> Loading()
        }
    }
}

private fun introText(s: Skill) = when (s) {
    Skill.GRAMMAR -> "Вопросы начнутся с простых и будут усложняться, пока вы отвечаете верно. Если не знаете ответа, нажмите «Не знаю»: угадывание исказит результат."
    Skill.VOCABULARY -> "Нужно выбрать значение слова, найти перевод или вписать слово в предложение."
    Skill.READING -> "Прочитайте текст и ответьте на вопросы. Следующий текст будет сложнее."
    Skill.LISTENING -> "Включите звук или наденьте наушники. Каждую запись можно прослушать дважды, текст записи не показывается."
    Skill.WRITING -> "Напишите несколько коротких текстов. Оцениваются грамматика, лексика, структура и полнота ответа."
    Skill.SPEAKING -> "Вы прочитаете фразу вслух и ответите на вопрос. Запись обрабатывается на телефоне. Лучше быть в тихом месте."
}

@Composable
private fun Speech(m: DiagnosticVm) {
    MicButton { m.clearRetry(); m.spoke(it) }
    val mic by LocalContainer.current.mic.state.collectAsStateWithLifecycle()
    if (m.speechRetry && mic == com.englishmaster.app.speech.MicState.Idle) Notice("Не удалось разобрать речь. Попробуйте ещё раз: ближе к микрофону и чуть громче.")
    TextButton(m::stopSpeaking, Modifier.fillMaxWidth()) { Text("Закончить раздел") }
}

@Composable
private fun PassageQuestions(qs: List<Question>, onSubmit: (List<Boolean>) -> Unit, enabled: Boolean = true) {
    val given = remember { mutableStateMapOf<String, String>() }; val opts = remember { qs.associate { it.id to it.options.shuffled() + "Не знаю" } }
    qs.forEach { q -> QuestionView(q, opts.getValue(q.id), given[q.id] ?: "", { given[q.id] = it }) }
    Button({ onSubmit(qs.map { Answers.isCorrect(it, given[it.id]) }) }, Modifier.fillMaxWidth().height(52.dp), enabled = enabled && given.size == qs.size) { Text("Ответить") }
}

@Composable
fun ReportScreen(go: (String) -> Unit, onHome: () -> Unit) {
    val c = LocalContainer.current; val reports by c.repo.reports.collectAsStateWithLifecycle(emptyList())
    Screen("Результаты диагностики") {
        val r = reports.lastOrNull() ?: return@Screen Loading()
        val prev = reports.getOrNull(reports.size - 2)
        Panel(color = MaterialTheme.colorScheme.primaryContainer) {
            Text("Общий уровень", color = MaterialTheme.colorScheme.onPrimaryContainer)
            Text(r.overall?.let { "${it.name} · ${it.titleRu}" } ?: "Не определён", style = MaterialTheme.typography.headlineMedium, color = MaterialTheme.colorScheme.onPrimaryContainer)
            Text(if (r.overall == null) "Недостаточно данных: пройдите хотя бы один раздел." else "Не меньше половины навыков подтверждены на этом уровне или выше.", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onPrimaryContainer)
        }
        H("Навыки")
        r.results.forEach { s ->
            Panel {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) { Text(s.skill.icon); Text(s.skill.titleRu, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium); prev?.level(s.skill)?.let { p -> if (p != s.level) Muted("было $p") }; LevelChip(s.level) }
                if (s.level != null) { Bar(s.level!!.ordinal / 6f); Muted("Верно ${s.correct} из ${s.asked}. Точность оценки: ${s.confidence.titleRu}.") }
                s.notes.distinct().forEach { Muted(it) }
                if (s.level == null) TextButton({ go("diagnostic?skill=${s.skill}") }, contentPadding = PaddingValues(0.dp)) { Text("Пройти сейчас") }
            }
        }
        Section("Сильные стороны", r.strengths); Section("Слабые стороны", r.weaknesses); Section("Частые ошибки", r.frequentErrors)
        Section("Что изучить", r.topicsToStudy.mapNotNull { c.content.topic(it) }.map { "${it.title} — ${it.titleRu} (${it.level})" }.take(14)); Section("Рекомендации преподавателя", r.recommendations)
        Button(onHome, Modifier.fillMaxWidth().height(54.dp)) { Text("Перейти к программе") }
    }
}

@Composable private fun Section(title: String, items: List<String>) { if (items.isNotEmpty()) { H(title); Panel { items.forEach { Text("• $it", style = MaterialTheme.typography.bodyMedium) } } } }
