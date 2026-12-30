package com.englishmaster.app.ui

import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.englishmaster.core.*

private val NodeKind.vector: ImageVector get() = when (this) { NodeKind.WORDS -> Icons.Default.Translate; NodeKind.RULE -> Icons.Default.Lightbulb; NodeKind.TEXT -> Icons.AutoMirrored.Filled.MenuBook; NodeKind.AUDIO -> Icons.Default.Headphones; NodeKind.PHRASES -> Icons.AutoMirrored.Filled.Chat; NodeKind.TEST -> Icons.Default.EmojiEvents }
private val NodeKind.about get() = when (this) { NodeKind.WORDS -> "Новые слова со звуком, затем упражнения на них. Слова попадут в карточки для повторения."; NodeKind.RULE -> "Короткое правило и упражнения на него."; NodeKind.TEXT -> "Короткий текст с озвучкой, вопросы к нему и новые выражения. Нажмите на слово, чтобы увидеть перевод."; NodeKind.AUDIO -> "Запись с вопросами: сначала на общий смысл, потом на отдельные слова и фразы. Можно пройти и без звука, по тексту."; NodeKind.PHRASES -> "Соберите фразы, запишите на слух и произнесите вслух."; NodeKind.TEST -> "Вопросы по всему разделу. Нужно 75 % верных ответов." }

fun lessonRoute(id: String) = "lesson/${android.net.Uri.encode(id)}"

private sealed interface Row { data class Head(val u: PathUnit, val done: Int) : Row; data class Step(val u: PathUnit, val n: PathNode, val i: Int, val st: NodeStatus) : Row }

/** Главный экран: дорожка уроков от A0 до C2. */
@Composable
fun PathScreen(go: (String) -> Unit) {
    val c = LocalContainer.current; val r = c.repo
    val comp by r.dao.completions().collectAsStateWithLifecycle(null); val topics by r.dao.topics().collectAsStateWithLifecycle(null); val reports by r.reports.collectAsStateWithLifecycle(null)
    val actNow by r.dao.activity().collectAsStateWithLifecycle(null); val planNow by r.dao.plan().collectAsStateWithLifecycle(null); val wordsNow by r.dao.words().collectAsStateWithLifecycle(null)
    val today = r.today; val rep = reports?.lastOrNull(); val rows = remember(comp, topics, reports) {
        if (comp == null || topics == null || reports == null) null else {
            val st = c.path.statuses(comp!!.filter { it.refId.startsWith("path:") }.map { it.refId }.toSet(), topics!!.filter { it.passed }.map { it.topicId }.toSet(), rep?.level(Skill.GRAMMAR))
            c.path.units.flatMap { u -> listOf(Row.Head(u, u.nodes.count { st[it.id] == NodeStatus.DONE })) + u.nodes.mapIndexed { i, n -> Row.Step(u, n, i, st.getValue(n.id)) } }
        }
    }
    // экран появляется целиком: иначе карточка плана сдвигала бы дорожку под пальцем
    val act = actNow; val plan = planNow; val words = wordsNow
    if (rows == null || act == null || plan == null || words == null) return Box(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background), Alignment.Center) { CircularProgressIndicator() }
    var open by remember { mutableStateOf<Row.Step?>(null) }
    Column(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background).statusBarsPadding(), horizontalAlignment = Alignment.CenterHorizontally) {
        val streak = Streak.current(r.activeDays(act), today); val xp = act.firstOrNull { it.day == today }?.xp ?: 0; val due = words.count { it.active && it.due <= today }
        Row(Modifier.widthIn(max = 720.dp).fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp), Arrangement.SpaceBetween, Alignment.CenterVertically) {
            Stat("🔥", "$streak", "Дней подряд: $streak") { go("progress") }; Stat("⚡", "$xp XP", "Очков сегодня: $xp") { go("progress") }
            Stat("🗂️", "$due", "Слов на повторение: $due") { go("cards") }; LevelChip(rep?.overall)
        }
        val tasks = plan.filter { it.day == today }
        if (tasks.isNotEmpty()) { val done = tasks.count { it.done }
            Panel(Modifier.widthIn(max = 720.dp).padding(horizontal = 16.dp).padding(bottom = 8.dp), { go("today") }, MaterialTheme.colorScheme.surfaceContainer) {
                Row(verticalAlignment = Alignment.CenterVertically) { Text("План на сегодня", Modifier.weight(1f), style = MaterialTheme.typography.titleMedium); Text("$done из ${tasks.size}", style = MaterialTheme.typography.titleMedium); Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null) }
                Bar(done / tasks.size.toFloat(), color = okColor)
            } }
        val at = rows.indexOfFirst { it is Row.Step && it.st == NodeStatus.CURRENT }.let { if (it < 0) rows.lastIndex else it }
        val list = rememberLazyListState((at - 2).coerceAtLeast(0))
        // после урока дорожка сама доезжает до следующего шага
        LaunchedEffect(at) { list.animateScrollToItem((at - 2).coerceAtLeast(0)) }
        LazyColumn(Modifier.widthIn(max = 720.dp).fillMaxWidth().weight(1f), list, PaddingValues(16.dp, 8.dp, 16.dp, 48.dp)) {
            items(rows.size, { i -> when (val x = rows[i]) { is Row.Head -> "h${x.u.number}"; is Row.Step -> x.n.id } }) { i ->
                when (val x = rows[i]) { is Row.Head -> UnitHeader(x) { go("topic/${x.u.topic.id}") }; is Row.Step -> Step(x) { open = x } }
            }
        }
    }
    open?.let { StepSheet(it, { open = null }) { route -> open = null; go(route) } }
}

@Composable
private fun Stat(icon: String, value: String, about: String, onClick: () -> Unit) = Row(Modifier.clip(RoundedCornerShape(12.dp)).clickable(onClick = onClick).padding(8.dp, 6.dp).semantics(mergeDescendants = true) { contentDescription = about }, Arrangement.spacedBy(6.dp), Alignment.CenterVertically) {
    Text(icon, style = MaterialTheme.typography.titleLarge); Text(value, style = MaterialTheme.typography.titleMedium)
}

@Composable
private fun UnitHeader(h: Row.Head, onGuide: () -> Unit) {
    val color = unitColors[(h.u.number - 1) % unitColors.size]
    Chunky(onGuide, Modifier.fillMaxWidth().padding(top = 20.dp, bottom = 12.dp), color, Color.White, label = "Раздел ${h.u.number}, ${h.u.topic.titleRu}. Открыть правило") {
        Row(Modifier.fillMaxWidth().padding(16.dp, 14.dp), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("Раздел ${h.u.number} · ${h.u.topic.level} · ${h.done} из ${h.u.nodes.size}", style = MaterialTheme.typography.labelLarge); Text(h.u.topic.titleRu, style = MaterialTheme.typography.titleLarge); Text(h.u.topic.title, style = MaterialTheme.typography.bodyMedium)
            }
            Icon(Icons.AutoMirrored.Filled.MenuBook, null)
        }
    }
}

private val zigzag = listOf(0, 52, 78, 52, 0, -52, -78, -52)

@Composable
private fun Step(s: Row.Step, onClick: () -> Unit) {
    val base = unitColors[(s.u.number - 1) % unitColors.size]; val cs = MaterialTheme.colorScheme; val side = if (s.u.number % 2 == 0) -1 else 1; val dx = zigzag[s.i % zigzag.size] * side
    val color = when (s.st) { NodeStatus.LOCKED -> cs.surfaceContainerHighest; NodeStatus.DONE -> Color(0xFFE0A100); else -> base }
    val text = when (s.st) { NodeStatus.LOCKED -> cs.outline; NodeStatus.DONE -> Color(0xFF3A2600); else -> Color.White }
    val state = when (s.st) { NodeStatus.LOCKED -> "закрыт"; NodeStatus.DONE -> "пройден"; else -> "можно начать" }
    val cur = s.st == NodeStatus.CURRENT
    Column(Modifier.fillMaxWidth().padding(vertical = 7.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.offset(x = dx.dp), Alignment.Center) {
            if (cur) { val p by rememberInfiniteTransition(label = "cur").animateFloat(.92f, 1.06f, infiniteRepeatable(tween(900), RepeatMode.Reverse), label = "p"); Box(Modifier.size(94.dp).scale(p).border(6.dp, base.copy(alpha = .28f), CircleShape)) }
            Chunky(onClick, Modifier.size(72.dp, 74.dp), color, text, shape = CircleShape, depth = 7.dp, label = "${s.n.kind.titleRu}, раздел ${s.u.number}, урок ${s.i + 1}, $state") {
                Icon(when (s.st) { NodeStatus.DONE -> Icons.Default.Check; NodeStatus.LOCKED -> Icons.Default.Lock; else -> s.n.kind.vector }, null, Modifier.padding(17.dp).size(33.dp))
            }
            // Арчи ждёт с той стороны, где есть место
            if (cur) Fox(Mood.HAPPY, Modifier.offset(x = if (dx > 0) (-98).dp else 98.dp).requiredSize(84.dp))
        }
        if (cur) Text("Начать: ${s.n.kind.titleRu.lowercase()}", Modifier.offset(x = (dx / 2).dp).padding(top = 6.dp), style = MaterialTheme.typography.labelLarge, color = cs.onSurface, textAlign = TextAlign.Center)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun StepSheet(s: Row.Step, close: () -> Unit, go: (String) -> Unit) = ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(true)) {
    Column(Modifier.fillMaxWidth().padding(horizontal = 24.dp).padding(bottom = 32.dp), Arrangement.spacedBy(12.dp)) {
        Text("${s.n.kind.icon}  ${s.n.kind.titleRu}", style = MaterialTheme.typography.headlineSmall); Muted("Раздел ${s.u.number}: ${s.u.topic.titleRu}")
        if (s.st == NodeStatus.LOCKED) {
            FoxSays("Этот урок откроется, когда вы пройдёте предыдущие.")
            // тема, которую ученик уже знает, не должна его задерживать
            OutlinedButton({ go("quiz/topic/${s.u.topic.id}") }, Modifier.fillMaxWidth().height(52.dp)) { Text("Знаю эту тему, сдать тест") }
        } else {
            Text(s.n.kind.about, style = MaterialTheme.typography.bodyLarge)
            BigButton(if (s.st == NodeStatus.DONE) "Повторить урок" else "Начать урок", { go(lessonRoute(s.n.id)) }, color = unitColors[(s.u.number - 1) % unitColors.size], content = Color.White)
        }
    }
}
