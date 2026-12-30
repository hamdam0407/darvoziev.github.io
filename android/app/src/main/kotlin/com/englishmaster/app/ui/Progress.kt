package com.englishmaster.app.ui

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.input.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.englishmaster.app.BuildConfig
import com.englishmaster.app.ai.*
import com.englishmaster.app.data.*
import com.englishmaster.core.*
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.*
import java.time.LocalDate

@Composable
fun ProgressScreen(go: (String) -> Unit) {
    val c = LocalContainer.current; val r = c.repo; val st by r.stats.collectAsStateWithLifecycle(Stats()); val act by r.dao.activity().collectAsStateWithLifecycle(emptyList()); val reports by r.reports.collectAsStateWithLifecycle(emptyList())
    val acc = load(st.answered) { r.accuracy() }.orEmpty(); val first = reports.firstOrNull(); val last = reports.lastOrNull(); val today = r.today
    Screen("My Progress") {
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) {
            val lv = Xp.level(st.xp); Row { Text("Уровень $lv", Modifier.weight(1f), style = MaterialTheme.typography.titleLarge); Text("🔥 ${Streak.current(r.activeDays(act), today)}", style = MaterialTheme.typography.titleLarge) }
            Bar((st.xp - Xp.floor(lv)) / (Xp.floor(lv + 1) - Xp.floor(lv)).toFloat(), color = MaterialTheme.colorScheme.secondary); Muted("${st.xp} XP · до уровня ${lv + 1} осталось ${Xp.floor(lv + 1) - st.xp}")
        }
        H("Навыки по диагностике"); Panel {
            Skill.entries.forEach { s -> val a = first?.level(s); val b = last?.level(s)
                Row(Modifier.padding(top = 4.dp), verticalAlignment = Alignment.CenterVertically) { Text(s.titleRu, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium); if (reports.size > 1 && a != null && a != b) Muted("$a → "); LevelChip(b) }
                Bar((b?.ordinal ?: 0) / 6f); acc[s]?.let { Text("Верных ответов за 2 недели: ${(it * 100).toInt()} %", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant) } }
            last?.let { val next = it.date + 30; Muted("Последняя диагностика: ${dateRu(it.date)}. Следующая: ${dateRu(maxOf(next, today))}.") }
            Row { TextButton({ go("report") }) { Text("Отчёт") }; TextButton({ go("diagnostic") }) { Text("Пройти заново") } }
        }
        if (first != null && last != null && reports.size > 1) { H("С первой диагностики"); Panel {
            Text("Общий уровень: ${first.overall ?: "—"} → ${last.overall ?: "—"}"); Text("Выучено слов: ${first.wordsLearned} → ${last.wordsLearned}"); Text("Выполнено заданий: ${first.tasksDone} → ${last.tasksDone}")
            val gone = first.frequentErrors - last.frequentErrors.toSet(); if (gone.isNotEmpty()) Text("Больше не встречаются ошибки: ${gone.take(5).joinToString("; ")}", style = MaterialTheme.typography.bodyMedium)
            if (last.frequentErrors.isNotEmpty()) Text("Остались: ${last.frequentErrors.take(5).joinToString("; ")}", style = MaterialTheme.typography.bodyMedium) } }
        H("Минуты занятий за 14 дней"); Panel { MinutesChart(act, today) }
        H("Календарь"); Panel { Calendar(act, today) }
        H("Статистика"); Panel { listOf("Выучено слов" to st.wordsLearned, "Сдано тем грамматики" to st.topicsPassed, "Прочитано текстов" to st.textsRead, "Прослушано аудио" to st.audiosDone, "Разговорных занятий" to st.speakingDone, "Написано текстов" to st.writingsDone, "Выполнено заданий плана" to st.tasksDone, "Верных ответов" to st.correct, "Часов в приложении" to act.sumOf { it.seconds } / 3600, "Лучшая серия, дней" to st.bestStreak).forEach { (t, v) -> Row { Text(t, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium); Text("$v", style = MaterialTheme.typography.labelLarge) } } }
        H("Достижения: ${Achievements.all.count { it.unlocked(st) }} из ${Achievements.all.size}")
        Achievements.all.sortedByDescending { it.unlocked(st) }.forEach { a -> val on = a.unlocked(st)
            Panel(Modifier.alpha(if (on) 1f else .75f), color = if (on) MaterialTheme.colorScheme.secondaryContainer else MaterialTheme.colorScheme.surfaceContainerLow) { Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) { Text(if (on) a.icon else "🔒", style = MaterialTheme.typography.headlineSmall); Column(Modifier.weight(1f), Arrangement.spacedBy(4.dp)) { Text(a.title, style = MaterialTheme.typography.titleMedium); Text(a.description, style = MaterialTheme.typography.bodyMedium); if (!on) { Bar(a.progress(st) / a.target.toFloat()); Muted("${a.progress(st)} / ${a.target}") } } } } }
    }
}

@Composable
private fun MinutesChart(act: List<ActivityDay>, today: Long) {
    val by = act.associateBy { it.day }; val v = (13 downTo 0).map { d -> (by[today - d]?.seconds ?: 0) / 60 }; val max = maxOf(v.max(), 10); val col = MaterialTheme.colorScheme.primary; val grid = MaterialTheme.colorScheme.outlineVariant
    Text("Больше всего за день: ${v.max()} мин. В среднем: ${v.average().toInt()} мин.", style = MaterialTheme.typography.bodyMedium)
    Canvas(Modifier.fillMaxWidth().height(120.dp).semantics { contentDescription = "Минуты по дням: ${v.joinToString()}" }) {
        val gap = 6.dp.toPx(); val w = (size.width - gap * 13) / 14; drawLine(grid, Offset(0f, size.height), Offset(size.width, size.height), 1.dp.toPx())
        v.forEachIndexed { i, x -> if (x > 0) { val h = size.height * x / max; drawRoundRect(col, Offset(i * (w + gap), size.height - h), Size(w, h), CornerRadius(4.dp.toPx())) } }
    }
    Row { Muted(dateRu(today - 13, "d MMM"), Modifier.weight(1f)); Muted("сегодня") }
}

@Composable
private fun Calendar(act: List<ActivityDay>, today: Long) {
    var shift by remember { mutableIntStateOf(0) }; val m = LocalDate.ofEpochDay(today).withDayOfMonth(1).minusMonths(shift.toLong()); val by = act.associateBy { it.day }; val lead = m.dayOfWeek.value - 1
    Row(verticalAlignment = Alignment.CenterVertically) { TextButton({ shift++ }) { Text("‹", style = MaterialTheme.typography.titleLarge) }; Text(dateRu(m.toEpochDay(), "LLLL yyyy"), Modifier.weight(1f), textAlign = TextAlign.Center, style = MaterialTheme.typography.titleMedium); TextButton({ shift-- }, enabled = shift > 0) { Text("›", style = MaterialTheme.typography.titleLarge) } }
    Row { listOf("Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс").forEach { Text(it, Modifier.weight(1f), textAlign = TextAlign.Center, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant) } }
    (0 until (lead + m.lengthOfMonth() + 6) / 7).forEach { w -> Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) { (0..6).forEach { d -> val n = w * 7 + d - lead + 1; val day = m.toEpochDay() + n - 1; val on = n in 1..m.lengthOfMonth(); val xp = if (on) by[day]?.xp ?: 0 else 0; val cs = MaterialTheme.colorScheme
        Box(Modifier.weight(1f).aspectRatio(1.15f).clip(RoundedCornerShape(8.dp)).background(when { !on -> cs.surface.copy(alpha = 0f); xp >= 100 -> cs.primary; xp > 0 -> cs.primaryContainer; else -> cs.surfaceContainerHigh }).then(if (on && day == today) Modifier.border(2.dp, cs.secondary, RoundedCornerShape(8.dp)) else Modifier), Alignment.Center) { if (on) Text("$n", style = MaterialTheme.typography.bodySmall, color = when { xp >= 100 -> cs.onPrimary; xp > 0 -> cs.onPrimaryContainer; else -> cs.onSurfaceVariant }) } } } }
    Muted("Светлый цвет — занятие было, тёмный — от 100 XP за день.")
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsScreen(s: Settings, go: (String) -> Unit) {
    val c = LocalContainer.current; val scope = rememberCoroutineScope(); val st by c.ai.status.collectAsStateWithLifecycle(); fun set(f: (Settings) -> Settings) { scope.launch { c.settings.update(f) } }
    var url by remember { mutableStateOf(s.serverUrl) }; var token by remember { mutableStateOf(s.token) }; var name by remember { mutableStateOf(s.name) }; var reset by remember { mutableStateOf(false) }
    Screen("Настройки") {
        H("Занятия"); Panel {
            OutlinedTextField(name, { name = it.take(30); set { x -> x.copy(name = name.trim()) } }, Modifier.fillMaxWidth(), label = { Text("Имя") }, singleLine = true)
            Text("Время в день"); MinutesPicker(s.minutes) { m -> scope.launch { c.settings.update { it.copy(minutes = m) }; c.repo.replan() } }; Muted("При изменении программа пересчитается.")
            HorizontalDivider(Modifier.padding(vertical = 8.dp)); ReminderSettings(s)
        }
        H("Оформление"); Panel { FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) { ThemeMode.entries.forEach { t -> FilterChip(s.theme == t, { set { it.copy(theme = t) } }, { Text(t.titleRu) }) } } }
        H("Звук"); Panel { Text("Скорость речи: ${"%.2f".format(s.speechRate)}×"); var v by remember(s.speechRate) { mutableFloatStateOf(s.speechRate) }; Slider(v, { v = it }, valueRange = .6f..1.3f, onValueChangeFinished = { set { it.copy(speechRate = v) } }); Row(verticalAlignment = Alignment.CenterVertically) { Muted("Проверить голос", Modifier.weight(1f)); SpeakButton("Good morning, how are you?") }
            Row(verticalAlignment = Alignment.CenterVertically) { Text("Звуки ответов в уроках", Modifier.weight(1f)); Switch(s.sounds, { v -> set { it.copy(sounds = v) } }) } }; SpeakerError()
        H("ИИ-модель"); Panel {
            Text("Модель работает на вашем компьютере, бесплатно. Введите его адрес в домашней сети.", style = MaterialTheme.typography.bodyMedium)
            OutlinedTextField(url, { url = it }, Modifier.fillMaxWidth(), label = { Text("Адрес сервера") }, placeholder = { Text("192.168.1.10:8000") }, singleLine = true, keyboardOptions = KeyboardOptions(autoCorrectEnabled = false, keyboardType = KeyboardType.Uri))
            OutlinedTextField(token, { token = it }, Modifier.fillMaxWidth(), label = { Text("Пароль сервера, если задан") }, singleLine = true, visualTransformation = PasswordVisualTransformation(), keyboardOptions = KeyboardOptions(autoCorrectEnabled = false, keyboardType = KeyboardType.Password))
            Button({ scope.launch { url = AiClient.normalizeUrl(url); c.settings.update { it.copy(serverUrl = url, token = token.trim()) }; c.ai.refresh(c.settings.flow.first()) } }, Modifier.fillMaxWidth()) { Text("Сохранить и проверить") }
            when (val a = st) {
                AiStatus.NotConfigured -> Muted("Не подключена. Приложение работает и без неё."); AiStatus.Checking -> LinearProgressIndicator(Modifier.fillMaxWidth()); is AiStatus.Offline -> Text(a.reason, color = MaterialTheme.colorScheme.error, style = MaterialTheme.typography.bodyMedium)
                is AiStatus.Online -> { Text("Подключено. Модель: ${a.info.model.ifEmpty { "нет" }}", color = okColor); if (a.info.models.size > 1) { Muted("Выберите модель"); FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) { a.info.models.forEach { m -> FilterChip(a.info.model == m, { set { it.copy(model = m) } }, { Text(m) }) } } }
                    if (a.info.stt) Row(verticalAlignment = Alignment.CenterVertically) { Column(Modifier.weight(1f)) { Text("Распознавать речь через Whisper"); Muted("Точнее, но запись отправляется на ваш компьютер") }; Switch(s.useWhisper, { v -> set { it.copy(useWhisper = v) } }) } else Muted("Whisper на сервере не установлен. Речь распознаётся на телефоне.") }
            }
        }
        ItemRow("ℹ️", "О приложении", "Версия ${BuildConfig.VERSION_NAME}, лицензии и источники", { go("about") })
        TextButton({ reset = true }) { Text("Удалить весь прогресс", color = MaterialTheme.colorScheme.error) }
    }
    if (reset) AlertDialog({ reset = false }, { TextButton({ reset = false; scope.launch { c.repo.resetAll(); java.io.File(c.appFilesDir, "diagnostic_partial.json").delete(); withContext(Dispatchers.Main) { go("welcome") } } }) { Text("Удалить", color = MaterialTheme.colorScheme.error) } }, dismissButton = { TextButton({ reset = false }) { Text("Отмена") } }, title = { Text("Удалить весь прогресс?") }, text = { Text("Слова, оценки, программа и беседы будут удалены с телефона. Отменить это нельзя.") })
}

@Composable
fun AboutScreen(back: () -> Unit) = Screen("О приложении", back) {
    Text("AI English Master ${BuildConfig.VERSION_NAME}", style = MaterialTheme.typography.headlineSmall)
    Text("Бесплатно, без подписок, рекламы и сбора данных. Прогресс хранится только на телефоне.", style = MaterialTheme.typography.bodyLarge)
    H("Работает без интернета"); Panel { Text("Диагностика, план, грамматика, карточки, чтение, аудио, словарь, распознавание речи, диалоги по сценарию и проверка письма по правилам.") }
    H("Нужен компьютер с моделью"); Panel { Text("Свободный разговор с преподавателем, живые диалоги, полный разбор письма, распознавание через Whisper.") }
    H("Как понимать оценки"); Panel { Text("Уровень CEFR здесь — учебный ориентир, а не официальный сертификат. Письмо и речь без ИИ-модели оцениваются по правилам и не выше B2. Оценка речи показывает, насколько её поняла программа, и не анализирует отдельные звуки.") }
    H("Источники и лицензии"); Panel { listOf("Словарь: Мюллер, 7-е издание (GPL)", "Синонимы и примеры: WordNet 3.0, Princeton University", "Транскрипция: CMU Pronouncing Dictionary (BSD)", "Уровни слов: cefrpy; частотность: wordfreq (Apache 2.0, данные CC BY-SA 4.0)", "Распознавание речи: Vosk и модель vosk-model-small-en-us-0.15 (Apache 2.0)", "Голоса: Piper; наборы LJ Speech (общественное достояние) и LibriTTS-R (CC BY 4.0)", "Шрифты: Nunito и Noto Sans (SIL Open Font License 1.1)", "Интерфейс: Jetpack Compose, Room, DataStore (Apache 2.0)", "Курс, тексты, диалоги и задания написаны для этого приложения").forEach { Text("• $it", style = MaterialTheme.typography.bodyMedium) } }
}
