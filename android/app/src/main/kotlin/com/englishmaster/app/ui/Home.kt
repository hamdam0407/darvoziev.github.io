package com.englishmaster.app.ui

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.englishmaster.app.data.*
import com.englishmaster.core.*
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

fun dateRu(day: Long, pattern: String = "d MMMM"): String = LocalDate.ofEpochDay(day).format(DateTimeFormatter.ofPattern(pattern, Locale("ru")))
val TaskKind.emoji get() = skill?.icon ?: when (this) { TaskKind.MISTAKES -> "🩹"; TaskKind.CHECKPOINT -> "📋"; else -> "🧭" }

@Composable
fun HomeScreen(s: Settings, back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val r = c.repo
    val plan by r.dao.plan().collectAsStateWithLifecycle(null); val act by r.dao.activity().collectAsStateWithLifecycle(emptyList())
    val reports by r.reports.collectAsStateWithLifecycle(emptyList()); val words by r.dao.words().collectAsStateWithLifecycle(emptyList()); val mistakes by r.dao.mistakeCount().collectAsStateWithLifecycle(0)
    val today = r.today; val tasks = plan?.filter { it.day == today }.orEmpty(); val done = tasks.count { it.done }; val rep = reports.lastOrNull()
    val xp = act.sumOf { it.xp }; val lv = Xp.level(xp); val streak = Streak.current(r.activeDays(act), today)
    Screen(if (s.name.isBlank()) "Здравствуйте!" else "Здравствуйте, ${s.name}!", back) {
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(18.dp)) {
                Ring(if (tasks.isEmpty()) 0f else done / tasks.size.toFloat()) { Column(horizontalAlignment = Alignment.CenterHorizontally) { Text("$done/${tasks.size}", style = MaterialTheme.typography.titleLarge); Muted("сегодня") } }
                Column(Modifier.weight(1f), Arrangement.spacedBy(4.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) { Text("Английский", style = MaterialTheme.typography.titleMedium); LevelChip(rep?.overall) }
                    Text("🔥 ${plural(streak, "день", "дня", "дней")} подряд"); Muted("Уровень $lv · $xp XP"); Bar((xp - Xp.floor(lv)) / (Xp.floor(lv + 1) - Xp.floor(lv)).toFloat(), color = MaterialTheme.colorScheme.secondary)
                }
            }
        }
        val unrated = rep?.results?.filter { it.level == null }.orEmpty()
        if (unrated.isNotEmpty()) Notice("Без оценки: ${unrated.joinToString { it.skill.titleRu.lowercase() }}. Программа станет точнее, если пройти эти разделы.", action = "Пройти: ${unrated.first().skill.titleRu.lowercase()}") { go("diagnostic?skill=${unrated.first().skill}") }
        Row(verticalAlignment = Alignment.CenterVertically) { H("Задания на сегодня", Modifier.weight(1f)); TextButton({ go("plan") }) { Text("Вся программа") } }
        if (plan == null) Loading()
        tasks.forEach { t -> ItemRow(t.kind.emoji, t.title, "${t.minutes} мин", { go(taskRoute(t.kind, t.refId)) }, t.done) }
        if (tasks.isNotEmpty() && done == tasks.size) Notice("План на сегодня выполнен. Хотите ещё? Повторите слова или поговорите с преподавателем.")
        val due = words.count { it.active && it.due <= today }
        if (due > 0 || mistakes > 0) {
            H("Стоит повторить")
            if (due > 0) ItemRow("🗂️", plural(due, "слово ждёт", "слова ждут", "слов ждут") + " повторения", "Интервальное повторение", { go("cards") })
            if (mistakes > 0) ItemRow("🩹", "Работа над ошибками", plural(mistakes, "ошибка", "ошибки", "ошибок") + " без исправления", { go("quiz/mistakes/all") })
        }
    }
}

@Composable
fun SkillsScreen(go: (String) -> Unit) {
    val c = LocalContainer.current; val reports by c.repo.reports.collectAsStateWithLifecycle(emptyList()); val rep = reports.lastOrNull()
    val routes = mapOf(Skill.GRAMMAR to ("grammar" to "Курс от A0 до C2 с тестами"), Skill.VOCABULARY to ("vocabulary" to "Карточки, повторение, словарь"), Skill.SPEAKING to ("speaking" to "Диалоги, произношение, ответы вслух"), Skill.LISTENING to ("listening" to "Диалоги, интервью, истории"), Skill.READING to ("reading" to "Тексты с переводом по нажатию"), Skill.WRITING to ("writing" to "Тексты с проверкой ошибок"))
    Screen("Навыки") { routes.forEach { (s, r) -> ItemRow(s.icon, s.titleEn, "${s.titleRu}. ${r.second}", { go(r.first) }) { LevelChip(rep?.level(s)) } } }
}

@Composable
fun PlanScreen(back: () -> Unit, go: (String) -> Unit) {
    val c = LocalContainer.current; val plan by c.repo.dao.plan().collectAsStateWithLifecycle(null)
    var h by remember { mutableStateOf(Horizon.WEEK) }; var open by remember { mutableStateOf<Long?>(c.repo.today) }; var shown by remember(h) { mutableIntStateOf(14) }
    val today = c.repo.today; val goals = load(h, plan) { if (plan == null) null else c.repo.goals(h) }
    Screen("Моя программа", back) {
        Row(Modifier.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(8.dp)) { Horizon.entries.forEach { FilterChip(h == it, { h = it }, { Text(it.titleRu) }) } }
        Panel(color = MaterialTheme.colorScheme.surfaceContainer) { Text("Цели на ${h.titleRu}", style = MaterialTheme.typography.titleMedium); goals?.forEach { Text("• $it", style = MaterialTheme.typography.bodyMedium) } ?: Muted("Считаю…") }
        Muted("Программа пересчитывается каждый день: учитывает ошибки, сданные темы и ваш темп.")
        val days = plan?.filter { it.day >= today && it.day < today + h.days }?.groupBy { it.day }?.toList() ?: return@Screen Loading()
        var month = ""
        days.take(shown).forEach { (d, ts) ->
            val mo = dateRu(d, "LLLL yyyy"); if (mo != month) { month = mo; H(mo.replaceFirstChar { it.uppercase() }) }
            Panel(onClick = { open = if (open == d) null else d }) {
                Row { Column(Modifier.weight(1f)) { Text("День ${d - today + 1}" + if (d == today) " · сегодня" else "", style = MaterialTheme.typography.titleMedium); Muted(dateRu(d, "EEEE, d MMMM")) }; Muted("${ts.sumOf { it.minutes }} мин") }
                if (open == d) ts.forEach { t -> Row(Modifier.fillMaxWidth().padding(top = 6.dp), Arrangement.spacedBy(10.dp), Alignment.CenterVertically) { Text(t.kind.emoji); Text(t.title, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium); if (t.done) Text("✓", color = okColor) else if (d == today) TextButton({ go(taskRoute(t.kind, t.refId)) }) { Text("Начать") } else Muted("${t.minutes} мин") } }
                else Muted(ts.joinToString(" · ") { it.title.substringBefore(" — ") })
            }
        }
        if (shown < days.size) OutlinedButton({ shown += 30 }, Modifier.fillMaxWidth()) { Text("Показать ещё ${minOf(30, days.size - shown)} дней") }
    }
}
