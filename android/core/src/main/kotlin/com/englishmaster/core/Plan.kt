package com.englishmaster.core

import kotlin.math.roundToInt

enum class TaskKind(val skill: Skill?) {
    GRAMMAR_LESSON(Skill.GRAMMAR), GRAMMAR_TEST(Skill.GRAMMAR), VOCAB(Skill.VOCABULARY), READING(Skill.READING), LISTENING(Skill.LISTENING),
    SPEAKING_DRILL(Skill.SPEAKING), SPEAKING_DIALOG(Skill.SPEAKING), WRITING(Skill.WRITING), MISTAKES(null), CHECKPOINT(null), DIAGNOSTIC(null),
}

/** Одно задание плана. day — номер дня (epoch day). */
data class PlanTask(val day: Long, val order: Int, val kind: TaskKind, val refId: String, val title: String, val minutes: Int, val done: Boolean = false)

data class PlanInput(
    val today: Long,
    val levels: Map<Skill, Level?>,
    /** Темы с ошибками, от самых проблемных. */
    val weakTopics: List<String> = emptyList(),
    val passedTopics: Set<String> = emptySet(),
    val doneRefs: Set<String> = emptySet(),
    val minutesPerDay: Int = 45,
    /** Доля выполненных заданий за последние дни (1.0 — всё) или null, если данных ещё нет. */
    val completion: Double? = null,
    /** Точность ответов по навыкам за последнее время, 0..1. */
    val accuracy: Map<Skill, Double> = emptyMap(),
    val nextDiagnostic: Long = today + 30,
    /** С какого дня идёт текущая программа: от него считаются недели и очередь навыков. */
    val anchor: Long = today,
    /** Урок пройден, но тест ещё не сдан: тест ставится первым. */
    val pendingTest: String? = null,
    /** Сегодняшнее занятие грамматикой уже выполнено. */
    val grammarDoneToday: Boolean = false,
)

enum class Horizon(val days: Int, val titleRu: String) {
    WEEK(7, "7 дней"), MONTH(30, "30 дней"), QUARTER(90, "3 месяца"), HALF(180, "6 месяцев"), YEAR(365, "12 месяцев")
}

/**
 * Строит программу на год. Программы на 7, 30, 90, 180 и 365 дней — это части одного плана,
 * поэтому они всегда согласованы и пересчитываются вместе.
 */
class Planner(private val content: Content) {

    fun load(i: PlanInput): Int {
        val k = when { i.completion == null -> 1.0; i.completion < 0.4 -> 0.7; i.completion < 0.7 -> 0.85; else -> 1.0 }
        return ((i.minutesPerDay * k) / 5).roundToInt().coerceAtLeast(2) * 5
    }

    /** Вес навыка: слабые навыки и навыки с низкой точностью получают больше времени. */
    fun weights(i: PlanInput): Map<Skill, Double> {
        val known = i.levels.values.filterNotNull().map { it.ordinal }
        val avg = if (known.isEmpty()) 0.0 else known.average()
        val base = mapOf(Skill.LISTENING to 1.0, Skill.SPEAKING to 1.25, Skill.READING to 0.9, Skill.WRITING to 0.85)
        return base.mapValues { (s, b) ->
            val gap = avg - (i.levels[s]?.ordinal?.toDouble() ?: avg)
            val acc = i.accuracy[s]?.let { (0.8 - it).coerceIn(-0.2, 0.5) } ?: 0.0
            b * (1 + 0.45 * gap.coerceIn(-1.5, 2.5) + acc).coerceAtLeast(0.3)
        }
    }

    fun build(i: PlanInput, days: Int = Horizon.YEAR.days): List<PlanTask> {
        val out = ArrayList<PlanTask>(days * 5)
        val total = load(i)
        val w = weights(i)
        val credit = w.keys.associateWith { 0.0 }.toMutableMap()
        val grammar = grammarQueue(i)
        val read = queue(content.reading, i, Skill.READING, { it.level }, { it.id })
        val listen = queue(content.listening, i, Skill.LISTENING, { it.level }, { it.id })
        val write = queue(content.writing, i, Skill.WRITING, { it.level }, { it.id })
        val dialogs = queue(content.speaking.scenarios, i, Skill.SPEAKING, { it.level }, { it.id })
        var gi = 0; var ri = 0; var li = 0; var wi = 0; var si = 0
        var pendingTest = i.pendingTest?.let { content.topic(it) }
        // при малом времени дня — 2 слота практики, при большом — больше
        val slots = when { total <= 20 -> 1; total <= 50 -> 2; total <= 80 -> 3; else -> 4 }

        fun isDiagnostic(day: Long) = day >= i.nextDiagnostic && (day - i.nextDiagnostic) % 30 == 0L
        fun isCheckpoint(day: Long) = Math.floorMod(day - i.anchor, 7L) == 6L
        fun pickSkills(): List<Skill> {
            w.forEach { (s, v) -> credit[s] = credit.getValue(s) + v }
            val picked = LinkedHashSet<Skill>()
            repeat(slots) { val s = credit.filterKeys { it !in picked }.maxByOrNull { it.value }!!.key; picked += s; credit[s] = credit.getValue(s) - w.values.sum() / slots }
            return picked.toList()
        }
        // план пересчитывается ежедневно: повторяем прошедшие дни, чтобы продолжить очередь навыков, а не начинать её заново
        for (day in maxOf(i.anchor, i.today - 60) until i.today) if (!isCheckpoint(day)) si += pickSkills().count { it == Skill.SPEAKING }

        for (n in 0 until days) {
            val day = i.today + n
            var o = 0
            fun add(kind: TaskKind, ref: String, title: String, min: Int) { out += PlanTask(day, o++, kind, ref, title, min.coerceAtLeast(5)) }
            if (isDiagnostic(day)) {
                add(TaskKind.VOCAB, "words", "Повторение слов", 10)
                add(TaskKind.DIAGNOSTIC, "diagnostic", "Повторная диагностика всех навыков", 40)
                continue
            }
            if (isCheckpoint(day)) {
                add(TaskKind.VOCAB, "words", "Повторение слов недели", total / 4)
                add(TaskKind.CHECKPOINT, "week", "Контрольная работа за неделю", total / 3)
                add(TaskKind.MISTAKES, "mistakes", "Разбор ошибок недели", total / 5)
                add(TaskKind.SPEAKING_DRILL, "drill", "Произношение: чтение вслух", total / 5)
                continue
            }
            val gMin = round5(total * if (slots == 1) 0.4 else 0.27)
            val vMin = round5(total * if (slots == 1) 0.35 else 0.25)
            if (grammar.isNotEmpty() && !(n == 0 && i.grammarDoneToday)) {
                val test = pendingTest
                if (test != null) { add(TaskKind.GRAMMAR_TEST, test.id, "Тест: ${test.title}", gMin); pendingTest = null }
                else { if (grammar[gi % grammar.size].id == i.pendingTest) gi++; val t = grammar[gi++ % grammar.size]; add(TaskKind.GRAMMAR_LESSON, t.id, "${t.title} — ${t.titleRu}", gMin); pendingTest = t }
            }
            add(TaskKind.VOCAB, "words", "Новые слова и повторение", vMin)
            val each = round5((total - gMin - vMin).toDouble() / slots)
            for (s in pickSkills()) {
                when (s) {
                    Skill.READING -> read.at(ri++)?.let { add(TaskKind.READING, it.id, "Чтение: ${it.title}", each) }
                    Skill.LISTENING -> listen.at(li++)?.let { add(TaskKind.LISTENING, it.id, "Аудио: ${it.title}", each) }
                    Skill.WRITING -> write.at(wi++)?.let { add(TaskKind.WRITING, it.id, "Письмо: ${it.titleRu}", each) }
                    else -> if (si++ % 2 == 0) add(TaskKind.SPEAKING_DRILL, "drill", "Произношение: чтение вслух", each)
                        else dialogs.at(si / 2 - 1)?.let { add(TaskKind.SPEAKING_DIALOG, it.id, "Диалог: ${it.titleRu}", each) }
                }
            }
        }
        return out
    }

    /** Цели и ожидания на период. Срок роста — ориентир по нормативам CEFR (около 150–200 часов на уровень). */
    fun goals(i: PlanInput, h: Horizon, plan: List<PlanTask>): List<String> {
        val part = plan.filter { it.day < i.today + h.days }
        val topics = part.filter { it.kind == TaskKind.GRAMMAR_TEST }.map { it.refId }.distinct().size
        val hours = part.sumOf { it.minutes } / 60
        val lv = i.levels.values.filterNotNull().sorted().let { if (it.isEmpty()) Level.A0 else it[(it.size - 1) / 2] }
        val perLevel = listOf(60, 100, 140, 170, 200, 220, 250)[lv.ordinal]
        val pct = hours * 100 / perLevel
        return buildList {
            add("Грамматических тем: $topics")
            add("Новых слов: около ${newWordsPerDay(i) * h.days * 6 / 7}")
            add("Диалогов и занятий по речи: ${part.count { it.kind.skill == Skill.SPEAKING }}")
            add("Текстов и аудио: ${part.count { it.kind == TaskKind.READING || it.kind == TaskKind.LISTENING }}")
            add("Учебное время: $hours ч")
            if (lv != Level.C2) add(if (pct >= 100) "Ориентир: этого времени обычно хватает, чтобы перейти с $lv на ${lv.next()}. Рост подтвердит диагностика."
                else "Ориентир: примерно $pct % учебных часов, которые обычно нужны для перехода с $lv на ${lv.next()}.")
        }
    }

    fun newWordsPerDay(i: PlanInput): Int = (load(i) / 6).coerceIn(4, 15)

    private fun grammarQueue(i: PlanInput): List<GrammarTopic> {
        val start = i.levels[Skill.GRAMMAR] ?: Level.A0
        val weak = i.weakTopics.mapNotNull { content.topic(it) }.sortedBy { it.level }
        val fresh = content.grammar.filter { it.id !in i.passedTopics && it.level >= (if (start == Level.A0) Level.A0 else start.next()) }
        val below = content.grammar.filter { it.id !in i.passedTopics && it.level == start && start != Level.A0 }
        // пройденные темы идут в конец очереди для повторения
        val q = (weak + fresh.filter { it.level <= start.next() } + below + fresh).distinct()
        return (q + content.grammar.filter { it.id in i.passedTopics && it.level >= start.prev() }).distinct()
    }

    private fun <T> queue(all: List<T>, i: PlanInput, s: Skill, level: (T) -> Level, id: (T) -> String): List<T> {
        val lv = i.levels[s] ?: i.levels.values.filterNotNull().minOrNull() ?: Level.A0
        val from = all.filter { level(it) >= lv }.sortedBy { level(it) }.ifEmpty { all.sortedByDescending { level(it) }.take(4) }
        return from.filter { id(it) !in i.doneRefs } + from.filter { id(it) in i.doneRefs }
    }

    private fun <T> List<T>.at(n: Int): T? = if (isEmpty()) null else this[n % size]
    private fun round5(x: Double) = ((x / 5).roundToInt() * 5).coerceAtLeast(5)
}
