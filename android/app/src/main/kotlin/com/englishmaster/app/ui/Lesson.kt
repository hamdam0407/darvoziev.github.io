package com.englishmaster.app.ui

import androidx.activity.compose.BackHandler
import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.input.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.*
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.englishmaster.app.*
import com.englishmaster.app.data.Settings
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.first

data class Feedback(val ok: Boolean, val title: String, val answer: String?, val note: String, val words: List<MarkedWord> = emptyList())
data class LessonResult(val passed: Boolean, val xp: Int, val streak: Int)

class LessonVm(private val c: Container, val node: PathNode) : ViewModel() {
    val topic = c.content.topic(node.topicId)!!
    var state by mutableStateOf<LessonState?>(null); var intro by mutableStateOf(node.kind == NodeKind.RULE); var feedback by mutableStateOf<Feedback?>(null); var result by mutableStateOf<LessonResult?>(null)
    /** Номер показа: одно и то же задание может вернуться, и поля ввода должны очиститься. */
    var turn by mutableIntStateOf(0)
    /** Запись уже включали; ученик попросил текст вместо звука. */
    var heard by mutableStateOf(false); var listened by mutableStateOf(true); private set
    var given by mutableStateOf(""); val picked = mutableStateListOf<Int>()
    private val seen = HashSet<Exercise>(); private val wrongWords = HashSet<String>(); private val writes = ArrayList<Job>(); private var xpBefore = 0
    init { start() }

    fun start() { state = null; result = null; feedback = null; seen.clear(); wrongWords.clear(); heard = false; listened = true; reset()
        viewModelScope.launch { xpBefore = xpToday(); val known = c.repo.dao.allWords().filter { it.active }.map { it.wordId }.toSet(); state = LessonState(withContext(Dispatchers.Default) { c.lessons.lesson(node, known) }, node.kind != NodeKind.TEST) } }
    private suspend fun xpToday() = c.repo.dao.allActivity().firstOrNull { it.day == c.repo.today }?.xp ?: 0
    private fun reset() { given = ""; picked.clear(); turn++ }

    private fun judge(e: Exercise, ok: Boolean, answer: String, q: Question, skill: Skill, right: String?, note: String, words: List<MarkedWord> = emptyList()) {
        // в статистику идёт только первая попытка: повтор в конце урока закрепляет, но не стирает ошибку
        if (seen.add(e)) writes += c.scope.launch { c.repo.answer(skill, "path", node.topicId, q, answer, ok) }
        if (!ok && q.id.startsWith("wq_")) wrongWords += q.id.removePrefix("wq_").dropLast(2)
        val combo = (state?.combo ?: 0) + 1
        feedback = Feedback(ok, if (!ok) "Пока неверно" else if (combo >= 3) "🔥 $combo подряд!" else listOf("Верно!", "Отлично!", "Точно!").random(), right, note, words)
        viewModelScope.launch { if (c.settings.flow.first().sounds) if (ok) c.sounds.ok() else c.sounds.bad() }
    }

    fun check() { if (feedback != null) return
        when (val e = state?.current ?: return) {
            is Exercise.Choice -> { val g = given.trim(); val ok = Answers.isCorrect(e.q, g); 
                // в работе над ошибками вариантов на экране нет, поэтому они записываются в само задание
                judge(e, ok, g, if (e.q.id.startsWith("path:")) e.q.copy(prompt = e.q.prompt + "\nВарианты: " + e.options.joinToString(", ")) else e.q, e.skill, if (ok) null else e.q.answers.first(), e.q.explanation) }
            is Exercise.Build -> { val g = picked.joinToString(" ") { e.bank[it] }; phrase(e, e.en, e.ru, g, if (e.listen) Skill.LISTENING else Skill.GRAMMAR) }
            is Exercise.Dictate -> phrase(e, e.en, e.ru, given.trim(), Skill.LISTENING)
            else -> {}
        } }
    private fun phrase(e: Exercise, en: String, ru: String, g: String, s: Skill) { val ok = Sentences.same(g, en); judge(e, ok, g, Question("path:s:${en.hashCode()}", if (ru.isBlank()) "Составьте фразу из слов:\n${Sentences.tokens(en).map { it.lowercase() }.sorted().joinToString(" / ")}" else "Напишите по-английски:\n$ru", "input", emptyList(), listOf(en), if (ru.isBlank()) en else "$en — $ru"), s, if (ok) null else en, ru) }
    fun spoke(r: SpeechResult) { val e = state?.current as? Exercise.Speak ?: return; val p = c.speaking.readAloud(e.en, r); val ok = p.score >= 60
        judge(e, ok, r.text, Question("path:v:${e.en.hashCode()}", "Произнесите: ${e.en}", "input", emptyList(), listOf(""), e.ru), Skill.SPEAKING, null, if (ok) "Программа поняла вас на ${p.score} %." else p.comments.firstOrNull() ?: "Попробуйте произнести медленнее.", p.words) }
    fun matchMiss(en: String) { wrongWords += en; viewModelScope.launch { if (c.settings.flow.first().sounds) c.sounds.bad() } }

    fun next(ok: Boolean = feedback?.ok ?: true) { c.speaker.stop(); feedback = null; val s = state!!.next(ok); reset(); state = s; if (s.finished) finish(s) }
    fun drop(f: (Exercise) -> Boolean) { c.speaker.stop(); val s = state!!.without(f); reset(); state = s; if (s.finished) finish(s) }

    fun silent() { c.speaker.stop(); listened = false; val s = state!!.silent(); reset(); state = s }

    // запись идёт в общей области: выход с экрана в этот момент не теряет результат
    private fun finish(s: LessonState) { viewModelScope.launch {
        result = c.scope.async { writes.joinAll(); val ok = c.repo.lessonFinished(node, s.score, wrongWords.toSet(), listened); LessonResult(ok, xpToday() - xpBefore, Streak.current(c.repo.activeDays(c.repo.dao.allActivity()), c.repo.today)) }.await()
        if (result!!.passed && c.settings.flow.first().sounds) c.sounds.done()
    } }
}

@Composable
fun LessonScreen(id: String, settings: Settings, back: () -> Unit) {
    val c = LocalContainer.current; val node = c.path.node(id) ?: return Screen("Урок не найден", back) {}
    val m = vm("lesson$id") { LessonVm(it, node) }; var leaving by remember { mutableStateOf(false) }; val cs = MaterialTheme.colorScheme
    val s = m.state; val res = m.result; val busy = s != null && !s.finished && (s.done > 0 || m.feedback != null)
    fun leave() { if (busy) leaving = true else back() }
    BackHandler(busy) { leaving = true }
    DisposableEffect(Unit) { onDispose { c.speaker.stop(); c.speaker.clearError() } }
    if (res != null) return FinishScreen(m, res, settings, back)
    Column(Modifier.fillMaxSize().background(cs.background).statusBarsPadding().imePadding(), horizontalAlignment = Alignment.CenterHorizontally) {
        Row(Modifier.widthIn(max = 720.dp).fillMaxWidth().padding(4.dp, 4.dp, 16.dp, 4.dp), Arrangement.spacedBy(4.dp), Alignment.CenterVertically) {
            IconButton(::leave) { Icon(Icons.Default.Close, "Закрыть урок") }; Bar(s?.progress ?: 0f, Modifier.weight(1f).height(14.dp), okColor)
            if ((s?.combo ?: 0) >= 3) Text("🔥 ${s!!.combo}", Modifier.padding(start = 8.dp), style = MaterialTheme.typography.titleMedium)
        }
        val e = s?.current
        if (s == null || e == null) return@Column Loading()
        if (m.intro) { Column(Modifier.widthIn(max = 720.dp).weight(1f).verticalScroll(rememberScrollState()).padding(16.dp), Arrangement.spacedBy(12.dp)) {
                FoxSays("Сначала коротко о правиле. Потом сразу попробуем."); Text(m.topic.titleRu, style = MaterialTheme.typography.headlineSmall)
                Panel(color = cs.surfaceContainer) { m.topic.rules.forEach { Text(ipa("• $it"), style = MaterialTheme.typography.bodyLarge) } }
                m.topic.examples.take(3).forEach { x -> Row(verticalAlignment = Alignment.CenterVertically) { SpeakButton(x.en); Column { TapText(x.en); Muted(x.ru) } } }; SpeakerError()
            }; Box(Modifier.widthIn(max = 720.dp).navigationBarsPadding().padding(16.dp)) { BigButton("Понятно, начнём", { m.intro = false }) }; return@Column }
        Column(Modifier.widthIn(max = 720.dp).fillMaxWidth().weight(1f).verticalScroll(rememberScrollState()).padding(16.dp), Arrangement.spacedBy(16.dp)) {
            if (e in s.missed) Text("↻ Повторим прошлую ошибку", style = MaterialTheme.typography.labelLarge, color = cs.secondary)
            key(m.turn) { ExerciseBody(e, m) }
            c.speaker.error.collectAsStateWithLifecycle().value?.let { Notice(it, error = true) }
        }
        val f = m.feedback
        if (f != null) FeedbackPanel(f) { m.next() }
        else Column(Modifier.widthIn(max = 720.dp).fillMaxWidth().navigationBarsPadding().padding(16.dp, 8.dp, 16.dp, 16.dp), Arrangement.spacedBy(4.dp), Alignment.CenterHorizontally) {
            if (e.needsSound) TextButton({ if (m.node.kind == NodeKind.AUDIO) m.silent() else m.drop { it.needsSound } }) { Text("Сейчас не могу слушать") }
            if (e is Exercise.Speak) TextButton({ m.drop { it is Exercise.Speak } }) { Text("Сейчас не могу говорить") }
            when (e) { is Exercise.Learn -> BigButton("Запомнил(а), дальше", { m.next(true) }); is Exercise.Match, is Exercise.Speak -> {}
                is Exercise.Story -> BigButton("К вопросам", { m.next(true) }, enabled = !e.listen || m.heard)
                else -> BigButton("Проверить", m::check, enabled = if (e is Exercise.Build) m.picked.isNotEmpty() else m.given.isNotBlank()) }
        }
    }
    if (leaving) AlertDialog({ leaving = false }, { TextButton({ leaving = false }) { Text("Остаться") } }, dismissButton = { TextButton({ leaving = false; back() }) { Text("Выйти", color = cs.error) } }, icon = { Fox(Mood.SAD) }, title = { Text("Выйти из урока?") }, text = { Text("Урок придётся начать заново. Очки за верные ответы сохранятся.") })
}

@Composable
private fun FeedbackPanel(f: Feedback, next: () -> Unit) { val cs = MaterialTheme.colorScheme
    val on = if (f.ok) cs.onTertiaryContainer else cs.onErrorContainer
    var up by remember { mutableStateOf(false) }; LaunchedEffect(Unit) { up = true }
    AnimatedVisibility(up, enter = slideInVertically { it } + fadeIn()) {
        Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp), color = if (f.ok) cs.tertiaryContainer else cs.errorContainer, contentColor = on) {
            Column(Modifier.navigationBarsPadding().padding(16.dp), Arrangement.spacedBy(12.dp)) {
                Row(Modifier.fillMaxWidth().heightIn(max = 260.dp).verticalScroll(rememberScrollState()).semantics { liveRegion = LiveRegionMode.Polite }, Arrangement.spacedBy(12.dp)) {
                    Fox(if (f.ok) Mood.CHEER else Mood.SAD, Modifier.size(68.dp))
                    Column(Modifier.weight(1f), Arrangement.spacedBy(4.dp)) {
                        Text(f.title, style = MaterialTheme.typography.headlineSmall); f.answer?.let { Text("Правильный ответ: $it", style = MaterialTheme.typography.titleMedium) }
                        if (f.words.isNotEmpty()) Surface(shape = MaterialTheme.shapes.small, color = cs.surface) { Column(Modifier.padding(10.dp)) { MarkedText(f.words) } }
                        if (f.note.isNotBlank()) Text(ipa(f.note), style = MaterialTheme.typography.bodyMedium)
                    }
                }
                BigButton("Дальше", next, color = if (f.ok) cs.tertiary else cs.error, content = if (f.ok) cs.onTertiary else cs.onError)
            }
        }
    }
}

@Composable private fun Task(text: String) = Text(ipa(text), Modifier.semantics { heading() }, style = MaterialTheme.typography.headlineSmall)

/** Плашка со словом или вариантом ответа. */
@Composable
private fun Tile(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, on: Boolean = false, enabled: Boolean = true, mark: Boolean? = null) { val cs = MaterialTheme.colorScheme
    val bg = when (mark) { true -> cs.tertiaryContainer; false -> cs.errorContainer; null -> if (on) cs.primaryContainer else cs.surfaceContainerLowest }
    val line = when (mark) { true -> cs.tertiary; false -> cs.error; null -> if (on) cs.primary else cs.outlineVariant }
    val fg = when (mark) { true -> cs.onTertiaryContainer; false -> cs.onErrorContainer; null -> if (on) cs.onPrimaryContainer else cs.onSurface }
    Box(modifier.background(line, RoundedCornerShape(14.dp)).padding(1.5.dp, 1.5.dp, 1.5.dp, 4.dp).background(bg, RoundedCornerShape(12.5.dp)).clickable(enabled = enabled, role = Role.Button, onClick = onClick).semantics { selected = on }.padding(14.dp, 11.dp), Alignment.Center) { Text(ipa(text), color = fg, style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center) }
}

@Composable
private fun Listen(text: String, voice: String = "F1") { val c = LocalContainer.current
    fun say(rate: Float = 1f) = c.speaker.play(listOf(text), rate, text, listOf(voice))
    LaunchedEffect(Unit) { say() }
    Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(16.dp, Alignment.CenterHorizontally), Alignment.CenterVertically) {
        Chunky({ say() }, Modifier.size(104.dp, 104.dp), shape = RoundedCornerShape(26.dp), depth = 6.dp, label = "Прослушать") { Icon(Icons.AutoMirrored.Filled.VolumeUp, null, Modifier.padding(26.dp).size(46.dp)) }
        Chunky({ say(.65f) }, Modifier.width(72.dp), MaterialTheme.colorScheme.secondaryContainer, MaterialTheme.colorScheme.onSecondaryContainer, shape = RoundedCornerShape(20.dp), label = "Прослушать медленно") { Text("🐢", Modifier.padding(16.dp), style = MaterialTheme.typography.headlineSmall) }
    }
}

@Composable
private fun Field(m: LessonVm, label: String) = OutlinedTextField(m.given, { if (m.feedback == null) { m.given = it.replace("\n", ""); if ('\n' in it && m.given.isNotBlank()) m.check() } }, Modifier.fillMaxWidth(), readOnly = m.feedback != null, label = { Text(label) }, isError = m.feedback?.ok == false, shape = MaterialTheme.shapes.medium,
    keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.None, autoCorrectEnabled = false, keyboardType = KeyboardType.Text, imeAction = ImeAction.Done), keyboardActions = KeyboardActions(onDone = { if (m.given.isNotBlank()) m.check() }))

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ExerciseBody(e: Exercise, m: LessonVm) { val c = LocalContainer.current; val done = m.feedback != null
    when (e) {
        is Exercise.Learn -> { Task("Новое слово"); LaunchedEffect(Unit) { c.speaker.say(e.word.id) }
            Panel(color = MaterialTheme.colorScheme.surfaceContainer) {
                Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { Text(e.word.id, style = MaterialTheme.typography.headlineMedium); Muted("[${e.word.ipa}] · ${e.word.posRu}") }; SpeakButton(e.word.id) }
                Text(e.word.ru, style = MaterialTheme.typography.titleLarge)
                if (e.word.example.isNotBlank()) { HorizontalDivider(Modifier.padding(vertical = 8.dp)); Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { TapText(e.word.example); if (e.word.exampleRu.isNotBlank()) Muted(e.word.exampleRu) }; SpeakButton(e.word.example) } }
            } }
        is Exercise.Story -> StoryBody(e, m)
        is Exercise.Choice -> { e.line?.let { Listen(it.text, it.speaker) }; e.from?.let { Source(it, m) }; Task(e.q.prompt)
            if (e.q.isChoice) e.options.forEach { o -> Tile(o, { m.given = o }, Modifier.fillMaxWidth(), m.given == o, !done, if (!done) null else if (o in e.q.answers) true else if (o == m.given) false else null) } else Field(m, "Ваш ответ") }
        is Exercise.Build -> { Task(if (e.listen) "Соберите то, что услышали" else "Соберите перевод"); if (e.listen) Listen(e.en, e.voice) else FoxSays(e.ru)
            Surface(Modifier.fillMaxWidth().heightIn(min = 118.dp), color = Color.Transparent, shape = MaterialTheme.shapes.medium, border = BorderStroke(2.dp, MaterialTheme.colorScheme.outlineVariant)) {
                FlowRow(Modifier.padding(10.dp), Arrangement.spacedBy(8.dp), Arrangement.spacedBy(8.dp)) { m.picked.toList().forEachIndexed { i, b -> Tile(e.bank[b], { m.picked.removeAt(i) }, enabled = !done, mark = m.feedback?.ok) } }
            }
            FlowRow(Modifier.fillMaxWidth(), Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally), Arrangement.spacedBy(8.dp)) { e.bank.forEachIndexed { i, w ->
                // на месте взятой плашки остаётся пустое место, чтобы остальные не прыгали
                if (i in m.picked) Box(Modifier.background(MaterialTheme.colorScheme.surfaceContainerHighest, RoundedCornerShape(14.dp)).padding(15.5.dp, 13.5.dp).clearAndSetSemantics { }) { Text(w, color = Color.Transparent, style = MaterialTheme.typography.bodyLarge) } else Tile(w, { m.picked += i }, enabled = !done) } } }
        is Exercise.Dictate -> { Task("Напишите то, что услышали"); Listen(e.en, e.voice); Field(m, "Фраза по-английски") }
        is Exercise.Speak -> { Task("Произнесите вслух"); Panel(color = MaterialTheme.colorScheme.surfaceContainer) { Row(verticalAlignment = Alignment.CenterVertically) { SpeakButton(e.en); Text(e.en, Modifier.weight(1f), style = MaterialTheme.typography.titleLarge) }; Muted(e.ru) }; if (!done) MicButton(maxSeconds = 20) { m.spoke(it) } }
        is Exercise.Match -> MatchBody(e, m)
    }
}

@Composable
private fun Player(p: Passage, m: LessonVm, onLine: (Int) -> Unit = {}) { val c = LocalContainer.current; val now by c.speaker.playing.collectAsStateWithLifecycle(); var line by remember { mutableIntStateOf(0) }
    // начинающим запись звучит медленнее
    var rate by rememberSaveable { mutableFloatStateOf(when (p.level) { Level.A0 -> .8f; Level.A1 -> .85f; Level.A2 -> .95f; else -> 1f }) }; val on = now == p.id
    Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(16.dp), Alignment.CenterVertically) {
        Chunky({ if (on) { c.speaker.stop(); onLine(-1) } else { m.heard = true; c.speaker.play(p.lines.map { it.text }, rate, p.id, p.lines.map { it.speaker }, { line = it; onLine(it) }, { onLine(-1) }) } }, Modifier.size(68.dp, 68.dp), shape = RoundedCornerShape(20.dp), label = if (on) "Остановить запись" else "Слушать запись") { Icon(if (on) Icons.Default.Stop else Icons.Default.PlayArrow, null, Modifier.padding(14.dp).size(36.dp)) }
        Column(Modifier.weight(1f), Arrangement.spacedBy(6.dp)) { Bar(if (on) (line + 1) / p.lines.size.toFloat() else 0f)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { listOf(.75f, 1f).forEach { r -> FilterChip(kotlin.math.abs(rate - r) < .06f, { rate = r }, { Text(if (r < 1) "Медленно" else "Обычно") }) } } }
    }
}

@Composable
private fun Passage(p: Passage, line: Int) = Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
    val roles = p.lines.map { it.speaker }.distinct()
    p.lines.forEachIndexed { i, l -> TapText((if (roles.size > 1) "— " else "") + l.text, Modifier.fillMaxWidth().then(if (i == line) Modifier.background(MaterialTheme.colorScheme.secondaryContainer, RoundedCornerShape(8.dp)) else Modifier).padding(6.dp, 2.dp)) }
}

@Composable
private fun StoryBody(e: Exercise.Story, m: LessonVm) { val p = e.p; var line by remember { mutableIntStateOf(-1) }
    Column { Task(p.title); Muted("${p.titleRu} · ${p.kind}") }
    if (e.listen) FoxSays("Послушайте запись. Потом я задам вопросы.") else Muted("Нажмите на слово, чтобы увидеть перевод.")
    Panel(color = MaterialTheme.colorScheme.surfaceContainer) { Player(p, m) { line = it } }
    if (!e.listen) { Passage(p, line); if (p.glossary.isNotEmpty()) Panel { Text("Пригодится", style = MaterialTheme.typography.titleMedium); p.glossary.forEach { Text("${it.en} — ${it.ru}", style = MaterialTheme.typography.bodyMedium) } } }
}

/** К вопросу можно вернуться в текст или ещё раз включить запись. */
@Composable
private fun Source(p: Passage, m: LessonVm) { var open by rememberSaveable { mutableStateOf(false) }; var line by remember { mutableIntStateOf(-1) }; val audio = m.node.kind == NodeKind.AUDIO && m.listened
    Panel(color = MaterialTheme.colorScheme.surfaceContainer) {
        if (audio) Player(p, m) { line = it }
        // расшифровка записи открывается после ответа, чтобы сначала сработал слух
        if (!audio || m.feedback != null) TextButton({ open = !open }, contentPadding = PaddingValues(0.dp)) { Text(if (open) "Скрыть текст" else "Показать текст") }
        if (open) Passage(p, line)
    }
}

@Composable
private fun MatchBody(e: Exercise.Match, m: LessonVm) { val c = LocalContainer.current; val scope = rememberCoroutineScope()
    var a by remember { mutableStateOf<String?>(null) }; var b by remember { mutableStateOf<String?>(null) }; var bad by remember { mutableStateOf<Pair<String, String>?>(null) }; val found = remember { mutableStateListOf<String>() }
    fun tryPair() { val x = a ?: return; val y = b ?: return; a = null; b = null; val ok = e.pairs.any { it.en == x && it.ru == y }
        if (ok) { found += x; if (found.size == e.pairs.size) scope.launch { delay(500); m.next(true) } } else { m.matchMiss(x); bad = x to y; scope.launch { delay(600); bad = null } } }
    Task("Найдите пары")
    Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(12.dp)) {
        Column(Modifier.weight(1f), Arrangement.spacedBy(10.dp)) { e.left.forEach { w -> val f = w in found; Tile(w, { a = w; c.speaker.say(w); tryPair() }, Modifier.fillMaxWidth(), a == w, !f && bad == null, if (f) true else if (bad?.first == w) false else null) } }
        Column(Modifier.weight(1f), Arrangement.spacedBy(10.dp)) { e.right.forEach { w -> val f = e.pairs.first { it.ru == w }.en in found; Tile(w, { b = w; tryPair() }, Modifier.fillMaxWidth(), b == w, !f && bad == null, if (f) true else if (bad?.second == w) false else null) } }
    }
}

@Composable
private fun FinishScreen(m: LessonVm, r: LessonResult, settings: Settings, back: () -> Unit) { val s = m.state!!; val cs = MaterialTheme.colorScheme; val remind = rememberReminder()
    Box(Modifier.fillMaxSize().background(cs.background)) {
        Column(Modifier.align(Alignment.TopCenter).widthIn(max = 560.dp).fillMaxSize().systemBarsPadding().padding(24.dp), Arrangement.spacedBy(16.dp), Alignment.CenterHorizontally) {
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), Arrangement.spacedBy(16.dp, Alignment.CenterVertically), Alignment.CenterHorizontally) {
                Fox(if (r.passed) Mood.CHEER else Mood.SAD, Modifier.size(168.dp))
                Text(if (!r.passed) "Почти получилось" else if (m.node.kind == NodeKind.TEST) "Раздел пройден!" else if (s.score == 100) "Без единой ошибки!" else "Урок пройден!", style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center)
                if (!r.passed) Text("Для прохождения нужно 75 %. Повторите правило и попробуйте ещё раз.", style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center)
                Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(10.dp)) { Award("Очки", "+${r.xp}", cs.secondary, cs.onSecondary); Award("Точность", "${s.score} %", cs.tertiary, cs.onTertiary); Award("Серия", plural(r.streak, "день", "дня", "дней"), cs.primary, cs.onPrimary) }
                if (s.bestCombo >= 5) Muted("Самая длинная серия верных ответов: ${s.bestCombo}")
                if (r.passed && settings.remindAt < 0) Panel(color = cs.surfaceContainer) { Text("Напоминать о занятии каждый день в это же время?"); remind.Message(); TextButton({ val t = java.time.LocalTime.now(); remind.set(t.hour * 60 + t.minute) }, contentPadding = PaddingValues(0.dp)) { Text("Включить напоминание") } }
            }
            if (!r.passed) { BigButton("Попробовать ещё раз", { m.start() }); TextButton(back) { Text("Вернуться к дорожке") } } else BigButton("Продолжить", back, color = cs.tertiary, content = cs.onTertiary)
        }
        if (r.passed) Confetti(Modifier.fillMaxSize())
    }
}

@Composable
private fun RowScope.Award(title: String, value: String, color: Color, on: Color) = Column(Modifier.weight(1f).background(color, RoundedCornerShape(16.dp)).padding(2.dp), horizontalAlignment = Alignment.CenterHorizontally) {
    Text(title, Modifier.padding(vertical = 4.dp), color = on, style = MaterialTheme.typography.labelLarge, maxLines = 1)
    Box(Modifier.fillMaxWidth().background(MaterialTheme.colorScheme.background, RoundedCornerShape(14.dp)).padding(4.dp, 14.dp), Alignment.Center) { Text(value, style = MaterialTheme.typography.titleLarge, color = color, maxLines = 1) }
}
