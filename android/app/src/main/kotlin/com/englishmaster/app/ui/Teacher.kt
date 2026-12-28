package com.englishmaster.app.ui

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import com.englishmaster.app.Container
import com.englishmaster.app.ai.*
import com.englishmaster.app.data.ChatEntity
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.first

class TeacherVm(private val c: Container) : ViewModel() {
    var mode by mutableStateOf(TutorMode.TEACHER); var partial by mutableStateOf<String?>(null); var error by mutableStateOf<String?>(null)
    var exercise by mutableStateOf<QuizState?>(null); var topicId by mutableStateOf<String?>(null); private var job: Job? = null
    val busy get() = partial != null

    fun switch(m: TutorMode) { stop(); mode = m; exercise = null; topicId = null; error = null }
    fun stop() { job?.cancel(); job = null }
    fun clear() { stop(); exercise = null; topicId = null; c.scope.launch { c.repo.dao.clearChat(mode.name) } }

    fun send(text: String, speak: Boolean = false) {
        if (text.isBlank() || busy) return
        val md = mode; error = null; exercise = null; topicId = null; partial = ""
        job = viewModelScope.launch {
            val dao = c.repo.dao; val now = System.currentTimeMillis()
            try {
                dao.add(ChatEntity(mode = md.name, role = "user", text = text.trim(), time = now))
                val p = withContext(Dispatchers.Default) { c.repo.profile() }
                val online = (c.ai.status.value as? AiStatus.Online)?.info?.model?.isNotEmpty() == true
                // экзаменатор берёт вопросы из курса: у них есть проверенные ответы
                val bank = md == TutorMode.EXAMINER && Regex("вопрос|проверь|экзамен|тест|question|test", RegexOption.IGNORE_CASE).containsMatchIn(text)
                if (online && !bank) {
                    val history = dao.chatTail(md.name, 14)
                    val lesson = if (md == TutorMode.TEACHER || md == TutorMode.EXAMINER) history.filter { it.role == "user" }.reversed().firstNotNullOfOrNull { c.tutor.findTopic(it.text) } else null
                    val sb = StringBuilder(); var saved = false
                    try {
                        c.ai.chat(c.settings.flow.first(), Prompts.system(md, p, lesson), history.filter { it.role != "offline" }.map { ChatMessage(it.role, it.text) }).collect { sb.append(it); partial = sb.toString() }
                        if (sb.isBlank()) throw AiException("Модель вернула пустой ответ")
                    } catch (e: AiException) { error = e.message; if (sb.isBlank()) return@launch offline(md, text, p) }
                    finally { if (sb.isNotBlank()) { saved = true; withContext(NonCancellable) { dao.add(ChatEntity(mode = md.name, role = "assistant", text = sb.toString().trim(), time = System.currentTimeMillis())) } } }
                    topicId = lesson?.id // проверенный урок курса рядом с ответом модели
                    if (saved && speak) c.speaker.say(sb.lines().filter { l -> !l.startsWith("✏️") && l.none { it in 'а'..'я' } }.joinToString(" "))
                } else offline(md, text, p)
                c.repo.addXp(1)
            } finally { partial = null }
        }
    }

    private suspend fun offline(md: TutorMode, text: String, p: LearnerProfile) {
        val r = withContext(Dispatchers.Default) { c.tutor.reply(md, text, p) }
        c.repo.dao.add(ChatEntity(mode = md.name, role = "offline", text = r.text, time = System.currentTimeMillis()))
        topicId = r.topicId; exercise = r.question?.let { QuizState(listOf(QuizItem(it, Skill.GRAMMAR, r.topicId))) }
    }
    fun answered(i: QuizItem, g: String, ok: Boolean) = c.scope.launch { c.repo.answer(i.skill, "tutor", i.topicId, i.q, g, ok) }
}

private fun starters(m: TutorMode, online: Boolean) = when (m) {
    TutorMode.TEACHER -> listOf("Объясни Present Simple", "Объясни артикли", "Объясни Present Perfect"); TutorMode.PARTNER -> if (online) listOf("Hi! How are you today?", "Let's talk about travelling.") else listOf("Yesterday I go to the cinema.")
    TutorMode.EXAMINER -> listOf("Проверь мои знания"); TutorMode.COACH -> if (online) listOf("Let's practise speaking.") else listOf("I am agree with you."); TutorMode.TRANSLATOR -> listOf("borrow", "опыт", "advice") ; TutorMode.ANALYST -> listOf("Разбери мой прогресс")
}

@Composable
fun TeacherScreen(go: (String) -> Unit) {
    val c = LocalContainer.current; val m = vm("teacher") { TeacherVm(it) }; val st by c.ai.status.collectAsStateWithLifecycle(); val scope = rememberCoroutineScope()
    val chat by remember(m.mode) { c.repo.dao.chat(m.mode.name) }.collectAsStateWithLifecycle(emptyList()); var text by remember { mutableStateOf("") }; val list = rememberLazyListState(); var mic by remember { mutableStateOf(false) }
    val online = (st as? AiStatus.Online)?.info?.model?.isNotEmpty() == true
    LaunchedEffect(chat.size, m.partial?.length?.div(80), m.exercise) { val n = list.layoutInfo.totalItemsCount; if (n > 0) list.animateScrollToItem(n - 1) }
    Screen("AI Teacher", actions = { if (chat.isNotEmpty()) IconButton(m::clear) { Icon(Icons.Default.DeleteOutline, "Очистить беседу") } }, scroll = false) {
        Row(Modifier.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(8.dp)) { TutorMode.entries.forEach { FilterChip(m.mode == it, { m.switch(it) }, { Text("${it.icon} ${it.titleRu}") }) } }
        LazyColumn(Modifier.weight(1f).fillMaxWidth(), list, verticalArrangement = Arrangement.spacedBy(10.dp)) {
            item { AiBanner(st, { scope.launch { c.ai.refresh(c.settings.flow.first()) } }) { go("settings") } }
            if (chat.isEmpty()) item { Panel { Text("${m.mode.icon} ${m.mode.titleRu}", style = MaterialTheme.typography.titleMedium); Muted(m.mode.about); starters(m.mode, online).forEach { s -> OutlinedButton({ m.send(s) }) { Text(s) } } } }
            items(chat, { it.id }) { e -> Column { if (e.role == "offline") Muted(if (online) "По материалам курса" else "Офлайн-помощник"); Bubble(e.role == "user", e.text)
                // небольшие модели часто забывают показать исправление, поэтому ошибки находят ещё и правила
                if (e.role == "user" && online && (m.mode == TutorMode.PARTNER || m.mode == TutorMode.COACH)) load(e.text) { withContext(Dispatchers.Default) { c.checker.check(e.text) } }?.takeIf { it.isNotEmpty() }?.let { i -> Panel(Modifier.padding(top = 6.dp)) { Issues("", i) } } } }
            m.partial?.let { p -> item { if (p.isEmpty()) LinearProgressIndicator(Modifier.fillMaxWidth()) else Bubble(false, p) } }
            m.error?.let { item { Notice(it, error = true) } }
            m.exercise?.let { q -> item { Panel { if (!q.finished) Quiz(q) { i, g, ok -> m.answered(i, g, ok) } else { Text(if (q.right > 0) "Верно, продолжаем!" else "Ничего страшного, повторим эту тему."); if (m.mode == TutorMode.EXAMINER) Button({ m.send("Следующий вопрос") }) { Text("Следующий вопрос") } } } } }
            m.topicId?.let { t -> item { TextButton({ go("topic/$t") }) { Text("Открыть урок: ${c.content.topic(t)?.title}") } } }
            item { Spacer(Modifier.height(4.dp)) }
        }
        SpeakerError()
        if (mic) MicButton(enabled = !m.busy) { r -> mic = false; if (r.text.isNotBlank()) m.send(r.text, speak = true) }
        Row(Modifier.padding(bottom = 10.dp), Arrangement.spacedBy(4.dp), Alignment.CenterVertically) {
            OutlinedTextField(text, { text = it.take(2000) }, Modifier.weight(1f), placeholder = { Text("Сообщение") }, maxLines = 4, shape = MaterialTheme.shapes.large)
            IconButton({ mic = !mic }) { Icon(if (mic) Icons.Default.KeyboardVoice else Icons.Default.Mic, if (mic) "Скрыть запись" else "Сказать голосом", tint = MaterialTheme.colorScheme.primary) }
            if (m.busy) FilledIconButton(m::stop) { Icon(Icons.Default.Stop, "Остановить ответ") } else FilledIconButton({ m.send(text); text = "" }, enabled = text.isNotBlank()) { Icon(Icons.AutoMirrored.Filled.Send, "Отправить") }
        }
    }
}

@Composable
fun AiBanner(st: AiStatus, retry: () -> Unit, setup: () -> Unit) = when (st) {
    is AiStatus.Online -> if (st.info.model.isEmpty()) Notice("Сервер подключён, но языковой модели на нём нет. Выполните на компьютере: ollama pull qwen2.5:3b", action = "Проверить снова", onAction = retry) else Text("ИИ-модель подключена: ${st.info.model}", style = MaterialTheme.typography.bodySmall, color = okColor)
    AiStatus.Checking -> Text("Проверяю связь с ИИ-моделью…", style = MaterialTheme.typography.bodySmall)
    is AiStatus.Offline -> Notice("ИИ-модель недоступна. ${st.reason} Пока отвечает офлайн-помощник.", action = "Проверить снова", onAction = retry)
    AiStatus.NotConfigured -> Notice("ИИ-модель не подключена. Сейчас отвечает офлайн-помощник: объясняет темы курса, проверяет фразы по правилам и переводит слова. Для свободного общения подключите бесплатную модель на компьютере.", action = "Подключить", onAction = setup)
}
