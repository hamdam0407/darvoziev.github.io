package com.englishmaster.app.ui

import android.Manifest
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.englishmaster.app.Container
import com.englishmaster.app.data.*
import com.englishmaster.app.speech.*
import com.englishmaster.core.*
import kotlinx.coroutines.*

val LocalContainer = staticCompositionLocalOf<Container> { error("no container") }

@Composable
inline fun <reified T : ViewModel> vm(key: String? = null, crossinline create: (Container) -> T): T {
    val c = LocalContainer.current
    return viewModel(key = key, factory = object : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST") override fun <V : ViewModel> create(modelClass: Class<V>): V = create(c) as V
    })
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Screen(title: String, onBack: (() -> Unit)? = null, actions: @Composable RowScope.() -> Unit = {}, bottom: @Composable () -> Unit = {}, scroll: Boolean = true, content: @Composable ColumnScope.() -> Unit) {
    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(title, maxLines = 1, overflow = TextOverflow.Ellipsis, style = MaterialTheme.typography.titleLarge) },
                navigationIcon = { if (onBack != null) IconButton(onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Назад") } }, actions = actions,
                colors = TopAppBarDefaults.topAppBarColors(containerColor = MaterialTheme.colorScheme.background),
            )
        },
        bottomBar = bottom, contentWindowInsets = WindowInsets.systemBars.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Top),
    ) { p ->
        Box(Modifier.fillMaxSize().padding(p).consumeWindowInsets(p).imePadding(), Alignment.TopCenter) {
            // на планшетах колонка не растягивается на весь экран
            Column(Modifier.widthIn(max = 720.dp).fillMaxWidth().then(if (scroll) Modifier.verticalScroll(rememberScrollState()) else Modifier.fillMaxHeight()).navigationBarsPadding().padding(horizontal = 16.dp).padding(bottom = if (scroll) 32.dp else 0.dp), Arrangement.spacedBy(12.dp), content = content)
        }
    }
}

@Composable
fun Panel(modifier: Modifier = Modifier, onClick: (() -> Unit)? = null, color: Color = MaterialTheme.colorScheme.surfaceContainerLow, content: @Composable ColumnScope.() -> Unit) {
    val m = modifier.fillMaxWidth()
    if (onClick != null) Surface(onClick, m, shape = MaterialTheme.shapes.medium, color = color) { Column(Modifier.padding(16.dp), Arrangement.spacedBy(6.dp), content = content) }
    else Surface(m, shape = MaterialTheme.shapes.medium, color = color) { Column(Modifier.padding(16.dp), Arrangement.spacedBy(6.dp), content = content) }
}

@Composable fun H(text: String, modifier: Modifier = Modifier) = Text(text, modifier.padding(top = 8.dp).semantics { heading() }, style = MaterialTheme.typography.titleMedium)
@Composable fun Muted(text: String, modifier: Modifier = Modifier) = Text(ipa(text), modifier, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)

@Composable
fun LevelChip(level: Level?, modifier: Modifier = Modifier) = Surface(modifier, shape = MaterialTheme.shapes.small, color = MaterialTheme.colorScheme.primaryContainer) {
    Text(level?.name ?: "—", Modifier.padding(horizontal = 8.dp, vertical = 2.dp), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onPrimaryContainer)
}

/** Строка списка: значок, заголовок, подпись и то, что справа. */
@Composable
fun ItemRow(icon: String, title: String, subtitle: String, onClick: () -> Unit, done: Boolean = false, trailing: @Composable () -> Unit = {}) = Panel(onClick = onClick) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
        Text(icon, style = MaterialTheme.typography.headlineSmall)
        Column(Modifier.weight(1f)) { Text(title, style = MaterialTheme.typography.titleMedium); if (subtitle.isNotEmpty()) Muted(subtitle) }
        if (done) Icon(Icons.Default.CheckCircle, "Выполнено", tint = okColor) else trailing()
    }
}

@Composable
fun Ring(value: Float, size: Int = 96, stroke: Int = 9, content: @Composable () -> Unit) {
    val a by animateFloatAsState(value.coerceIn(0f, 1f), tween(700), label = "ring")
    val track = MaterialTheme.colorScheme.surfaceContainerHighest; val main = MaterialTheme.colorScheme.primary
    Box(Modifier.size(size.dp).drawBehind {
        val w = stroke.dp.toPx(); val st = Stroke(w, cap = StrokeCap.Round); val o = androidx.compose.ui.geometry.Offset(w / 2, w / 2); val s = Size(this.size.width - w, this.size.height - w)
        drawArc(track, 0f, 360f, false, o, s, style = st); if (a > 0) drawArc(main, -90f, 360f * a, false, o, s, style = st)
    }, Alignment.Center) { content() }
}

@Composable
fun Bar(value: Float, modifier: Modifier = Modifier, color: Color = MaterialTheme.colorScheme.primary) {
    val a by animateFloatAsState(value.coerceIn(0f, 1f), tween(600), label = "bar")
    LinearProgressIndicator({ a }, modifier.fillMaxWidth().height(8.dp).clip(CircleShape), color, MaterialTheme.colorScheme.surfaceContainerHighest, StrokeCap.Round, 0.dp, {})
}

@Composable
fun SpeakButton(text: String, rate: Float = 1f, tint: Color = MaterialTheme.colorScheme.primary, voice: String? = null) {
    val sp = LocalContainer.current.speaker; val now by sp.playing.collectAsStateWithLifecycle()
    IconButton({ if (now == text) sp.stop() else sp.play(listOf(text), rate, text, listOfNotNull(voice)) }) {
        Icon(if (now == text) Icons.Default.Stop else Icons.AutoMirrored.Filled.VolumeUp, if (now == text) "Остановить" else "Прослушать", tint = tint)
    }
}

/** Ошибка озвучивания (нет голоса и т. п.) показывается там, где пользователь нажал кнопку. */
@Composable
fun SpeakerError() {
    val sp = LocalContainer.current.speaker; val e by sp.error.collectAsStateWithLifecycle()
    e?.let { Notice(it, error = true) }
    DisposableEffect(Unit) { onDispose { sp.stop(); sp.clearError() } }
}

@Composable
fun Notice(text: String, error: Boolean = false, action: String? = null, onAction: () -> Unit = {}) = Panel(color = if (error) MaterialTheme.colorScheme.errorContainer else MaterialTheme.colorScheme.secondaryContainer) {
    Text(text, style = MaterialTheme.typography.bodyMedium, color = if (error) MaterialTheme.colorScheme.onErrorContainer else MaterialTheme.colorScheme.onSecondaryContainer)
    if (action != null) TextButton(onAction, contentPadding = PaddingValues(0.dp)) { Text(action) }
}

/** Кнопка записи: первое нажатие — начать, второе — закончить. Сама запрашивает доступ к микрофону. */
@Composable
fun MicButton(enabled: Boolean = true, maxSeconds: Int = 120, onResult: (SpeechResult) -> Unit) {
    val c = LocalContainer.current; val st by c.mic.state.collectAsStateWithLifecycle(); val scope = rememberCoroutineScope()
    var error by remember { mutableStateOf<String?>(null) }
    val result by rememberUpdatedState(onResult)
    fun start() { error = null; c.speaker.stop(); scope.launch { try { result(c.mic.listen(maxSeconds)) } catch (e: CancellationException) { throw e } catch (e: Exception) { error = e.message ?: "Не удалось записать звук" } } }
    val ask = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { ok -> if (ok) start() else error = "Без доступа к микрофону это задание выполнить нельзя. Разрешите его в настройках телефона." }
    DisposableEffect(Unit) { onDispose { c.mic.stop() } }
    val listening = st as? MicState.Listening
    val scale by animateFloatAsState(1f + (listening?.level ?: 0f) * 0.35f, label = "mic")
    Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(8.dp), Alignment.CenterHorizontally) {
        Box(Modifier.size(104.dp), Alignment.Center) {
            if (listening != null) Box(Modifier.size(76.dp).scale(scale).background(MaterialTheme.colorScheme.error.copy(alpha = .22f), CircleShape))
            FilledIconButton(
                { when (st) { is MicState.Listening -> c.mic.stop(); MicState.Idle -> if (c.mic.hasPermission()) start() else ask.launch(Manifest.permission.RECORD_AUDIO); else -> {} } },
                Modifier.size(76.dp), enabled = enabled && (st == MicState.Idle || listening != null),
                colors = IconButtonDefaults.filledIconButtonColors(containerColor = if (listening != null) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary),
            ) {
                if (st == MicState.Preparing || st == MicState.Processing) CircularProgressIndicator(Modifier.size(28.dp), strokeWidth = 3.dp)
                else Icon(if (listening != null) Icons.Default.Stop else Icons.Default.Mic, if (listening != null) "Закончить запись" else "Начать запись", Modifier.size(34.dp))
            }
        }
        Muted(when (st) { MicState.Idle -> "Нажмите и говорите"; MicState.Preparing -> "Готовлю распознавание…"; is MicState.Listening -> "Говорите. Нажмите ещё раз, когда закончите"; MicState.Processing -> "Обрабатываю…" })
        if (!listening?.partial.isNullOrBlank()) Text(listening!!.partial, style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center)
        error?.let { Notice(it, error = true) }
    }
}

// ---------- вопросы ----------
data class QuizItem(val q: Question, val skill: Skill, val topicId: String?)

/** Состояние серии вопросов; живёт во ViewModel, поэтому переживает поворот экрана. */
class QuizState(val items: List<QuizItem>) {
    val options = items.map { it.q.options.shuffled() }
    var index by mutableIntStateOf(0)
    var given by mutableStateOf("")
    var checked by mutableStateOf<Boolean?>(null)
    var right by mutableIntStateOf(0)
    var finished by mutableStateOf(items.isEmpty())
    val item get() = items[index]
    val score get() = if (items.isEmpty()) 0 else right * 100 / items.size
    fun check(): Boolean { val ok = Answers.isCorrect(item.q, given); checked = ok; if (ok) right++; return ok }
    fun next() { if (index < items.lastIndex) { index++; given = ""; checked = null } else finished = true }
}

@Composable
fun QuestionView(q: Question, options: List<String>, given: String, onGiven: (String) -> Unit, checked: Boolean? = null, onSubmit: () -> Unit = {}) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(ipa(q.prompt), style = MaterialTheme.typography.titleLarge)
        if (q.isChoice) options.forEach { o ->
            val right = checked != null && o in q.answers; val wrong = checked == false && o == given; val sel = o == given
            val cs = MaterialTheme.colorScheme
            Surface(
                { if (checked == null) onGiven(o) }, Modifier.fillMaxWidth().semantics { selected = sel; role = Role.RadioButton }, enabled = checked == null, shape = MaterialTheme.shapes.medium,
                color = when { right -> cs.tertiaryContainer; wrong -> cs.errorContainer; sel -> cs.primaryContainer; else -> cs.surfaceContainerLow },
                contentColor = when { right -> cs.onTertiaryContainer; wrong -> cs.onErrorContainer; sel -> cs.onPrimaryContainer; else -> cs.onSurface },
                border = BorderStroke(if (sel || right) 2.dp else 1.dp, when { right -> cs.tertiary; wrong -> cs.error; sel -> cs.primary; else -> cs.outlineVariant }),
            ) { Row(Modifier.padding(16.dp, 14.dp), verticalAlignment = Alignment.CenterVertically) { Text(ipa(o), Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge); if (right) Icon(Icons.Default.Check, "Верно"); if (wrong) Icon(Icons.Default.Close, "Неверно") } }
        } else OutlinedTextField(
            given, onGiven, Modifier.fillMaxWidth(), readOnly = checked != null, singleLine = true, label = { Text("Ваш ответ") }, isError = checked == false,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.None, autoCorrectEnabled = false, keyboardType = KeyboardType.Text, imeAction = ImeAction.Done), keyboardActions = KeyboardActions(onDone = { if (given.isNotBlank()) onSubmit() }),
        )
    }
}

/** Серия вопросов с разбором каждого ответа. */
@Composable
fun Quiz(s: QuizState, onAnswer: (QuizItem, String, Boolean) -> Unit) {
    val it = s.item
    Bar((s.index + if (s.checked != null) 1 else 0) / s.items.size.toFloat())
    Muted("Вопрос ${s.index + 1} из ${s.items.size}")
    fun submit() { val g = s.given.trim(); onAnswer(it, g, s.check()) }
    AnimatedContent(s.index, transitionSpec = { (slideInHorizontally { w -> w / 4 } + fadeIn()) togetherWith fadeOut() }, label = "q") { i ->
        val x = s.items[i]; QuestionView(x.q, s.options[i], if (i == s.index) s.given else "", { v -> s.given = v }, if (i == s.index) s.checked else null, ::submit)
    }
    val ck = s.checked
    AnimatedVisibility(ck != null) {
        Panel(color = if (ck == true) MaterialTheme.colorScheme.tertiaryContainer else MaterialTheme.colorScheme.errorContainer) {
            val cc = if (ck == true) MaterialTheme.colorScheme.onTertiaryContainer else MaterialTheme.colorScheme.onErrorContainer
            Text(if (ck == true) "Верно" else "Правильный ответ: ${it.q.answers.first()}", style = MaterialTheme.typography.titleMedium, color = cc)
            Text(ipa(it.q.explanation), style = MaterialTheme.typography.bodyMedium, color = cc)
        }
    }
    if (ck == null) Button(::submit, Modifier.fillMaxWidth().height(52.dp), enabled = s.given.isNotBlank()) { Text("Проверить") }
    else Button(s::next, Modifier.fillMaxWidth().height(52.dp)) { Text(if (s.index < s.items.lastIndex) "Дальше" else "Завершить") }
}

@Composable
fun ResultPanel(score: Int, title: String, text: String) = Column(Modifier.fillMaxWidth().padding(vertical = 16.dp), Arrangement.spacedBy(12.dp), Alignment.CenterHorizontally) {
    Ring(score / 100f, 132, 12) { Text("$score %", style = MaterialTheme.typography.headlineSmall) }
    Text(title, style = MaterialTheme.typography.headlineSmall, textAlign = TextAlign.Center)
    Muted(text)
}

@Composable
fun Issues(text: String, issues: List<Issue>) {
    val cs = MaterialTheme.colorScheme
    if (text.isNotBlank()) Text(buildAnnotatedString {
        append(text)
        issues.forEach { if (it.start < it.end && it.end <= text.length) addStyle(SpanStyle(background = cs.errorContainer, color = cs.onErrorContainer), it.start, it.end) }
    }, style = MaterialTheme.typography.bodyLarge)
    issues.forEach { i ->
        Column(Modifier.fillMaxWidth().padding(top = 4.dp)) {
            if (i.wrong.isNotEmpty()) Text(buildAnnotatedString {
                withStyle(SpanStyle(color = cs.error, textDecoration = TextDecoration.LineThrough)) { append(i.wrong) }
                i.suggestion?.let { append("  →  "); withStyle(SpanStyle(color = cs.tertiary, fontWeight = FontWeight.SemiBold)) { append(it) } }
            })
            Muted(i.message)
        }
    }
}

/** Английский текст, в котором можно нажать на любое слово и увидеть перевод. */
@Composable
fun TapText(text: String, modifier: Modifier = Modifier, style: TextStyle = MaterialTheme.typography.bodyLarge) {
    var word by remember { mutableStateOf<String?>(null) }
    val annotated = remember(text) {
        buildAnnotatedString {
            var at = 0
            for (m in Regex("[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'’]*").findAll(text)) {
                append(text.substring(at, m.range.first))
                withLink(LinkAnnotation.Clickable("w", TextLinkStyles(SpanStyle())) { word = m.value }) { append(m.value) }
                at = m.range.last + 1
            }
            append(text.substring(at))
        }
    }
    Text(annotated, modifier, style = style)
    word?.let { WordSheet(it) { word = null } }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun WordSheet(raw: String, onClose: () -> Unit) {
    val c = LocalContainer.current; val scope = rememberCoroutineScope()
    val e by produceState<Result<DictEntry?>?>(null, raw) { val v = withContext(Dispatchers.IO) { runCatching { c.dictionary.find(raw) } }; onMain { value = v } }
    var added by remember(raw) { mutableStateOf(false) }
    ModalBottomSheet(onClose) {
        Column(Modifier.verticalScroll(rememberScrollState()).padding(horizontal = 24.dp).padding(bottom = 32.dp), Arrangement.spacedBy(8.dp)) {
            val d = e?.getOrNull()
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) { Text(d?.word ?: raw, style = MaterialTheme.typography.headlineSmall); if (!d?.ipa.isNullOrBlank()) Muted("[${d!!.ipa}]") }
                SpeakButton(d?.word ?: raw)
            }
            when {
                e == null -> CircularProgressIndicator()
                d == null -> Muted("В офлайн-словаре нет этого слова. Возможно, это имя или название.")
                else -> { d.ru.lines().take(5).forEach { Text("• $it", style = MaterialTheme.typography.bodyLarge) }
                    Button({ scope.launch { c.repo.addWord(d); added = true } }, Modifier.fillMaxWidth(), enabled = !added) { Text(if (added) "Добавлено в карточки" else "Учить это слово") } }
            }
        }
    }
}

@Composable fun Loading() = Box(Modifier.fillMaxWidth().height(240.dp), Alignment.Center) { CircularProgressIndicator() }
/** Состояние экрана меняем только на главном потоке: запись из фонового во время построения экрана может потеряться. */
suspend fun onMain(f: () -> Unit) = withContext(Dispatchers.Main.immediate) { f() }
@Composable fun <T> load(vararg keys: Any?, f: suspend () -> T): T? = produceState<T?>(null, *keys) { value = null; val v = f(); onMain { value = v } }.value
fun plural(n: Int, one: String, few: String, many: String): String { val a = n % 100; val b = n % 10; return "$n " + if (a in 11..14) many else when (b) { 1 -> one; in 2..4 -> few; else -> many } }
