package com.englishmaster.app.data

import androidx.room.withTransaction
import com.englishmaster.core.*
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.time.LocalDate

data class Card(val id: String, val ru: String, val ipa: String, val word: Word?, val progress: WordProgress)

/** Единственная точка доступа к прогрессу ученика. */
class Repository(private val db: StudyDb, val settings: SettingsStore, val content: Content, private val clock: () -> Long = { LocalDate.now().toEpochDay() }) {
    val dao = db.dao()
    private val json = Json { ignoreUnknownKeys = true }
    private val planner = Planner(content)
    private val planLock = Mutex()
    val today: Long get() = clock()

    // ---------- потоки для интерфейса ----------
    val reports: Flow<List<DiagnosticReport>> = dao.diagnostics().map { l -> l.map { json.decodeFromString<DiagnosticReport>(it.json) } }

    val stats: Flow<Stats> = combine(dao.activity(), dao.words(), dao.topics(), dao.completions(), combine(dao.answered(), dao.correct(), reports) { a, c, r -> Triple(a, c, r) }) { act, words, topics, comp, (answered, correct, reps) ->
        val first = reps.firstOrNull(); val last = reps.lastOrNull()
        Stats(
            xp = act.sumOf { it.xp }, bestStreak = Streak.best(activeDays(act)), wordsLearned = words.count { it.active && it.srs().learned },
            tasksDone = act.sumOf { it.tasks }, topicsPassed = topics.count { it.passed },
            textsRead = comp.filter { it.skill == Skill.READING }.map { it.refId }.distinct().size, audiosDone = comp.filter { it.skill == Skill.LISTENING }.map { it.refId }.distinct().size,
            speakingDone = comp.count { it.skill == Skill.SPEAKING }, writingsDone = comp.count { it.skill == Skill.WRITING }, diagnostics = reps.size,
            correct = correct, answered = answered,
            lessons = comp.filter { it.refId.startsWith("path:") }.map { it.refId }.distinct().size, perfectLessons = comp.count { it.refId.startsWith("path:") && it.score == 100 },
            skillsImproved = if (first == null || last == null || reps.size < 2) 0 else Skill.entries.count { s -> val a = first.level(s); val b = last.level(s); a != null && b != null && b > a },
        )
    }

    fun activeDays(a: List<ActivityDay>): Set<Long> = a.filter { it.xp > 0 }.map { it.day }.toSet()

    // ---------- учёт ----------
    suspend fun addXp(xp: Int, tasks: Int = 0) = dao.addActivity(today, xp, 0, tasks)
    suspend fun addTime(seconds: Int) { if (seconds in 1..14_400) dao.addActivity(today, 0, seconds, 0) }

    suspend fun answer(skill: Skill, source: String, topicId: String?, q: Question, given: String, correct: Boolean) {
        dao.log(AnswerLog(day = today, skill = skill, source = source, topicId = topicId, questionId = q.id, prompt = q.prompt, given = given, expected = q.answers.first(), explanation = q.explanation, correct = correct))
        if (correct) { dao.resolve(q.id); addXp(Xp.CORRECT) }
    }

    /** Ошибка из письма или речи: попадает в список частых ошибок и влияет на план. */
    suspend fun logIssues(skill: Skill, source: String, issues: List<Issue>) = issues.filter { it.wrong.isNotBlank() && it.kind == "grammar" }.take(10).forEach {
        dao.log(AnswerLog(day = today, skill = skill, source = source, topicId = it.topicId, questionId = "$source:${it.wrong.lowercase()}", prompt = "Исправьте: ${it.wrong}", given = it.wrong, expected = it.suggestion ?: "", explanation = it.message, correct = false))
    }

    suspend fun complete(refId: String, skill: Skill, score: Int, text: String = "", details: String = "") =
        dao.add(Completion(refId = refId, skill = skill, score = score, day = today, text = text, json = details))

    // ---------- слова ----------
    fun card(p: WordProgress): Card? {
        val w = content.word(p.wordId)
        return if (w != null) Card(w.id, w.ru, w.ipa, w, p) else p.customRu?.let { Card(p.wordId, it, p.customIpa ?: "", null, p) }
    }

    /** Карточки на сегодня: сначала просроченные, затем новые слова уровня ученика. */
    suspend fun session(limit: Int = 40): List<Card> {
        val all = dao.allWords(); val known = all.associateBy { it.wordId }
        val due = all.filter { it.active && it.due <= today }.sortedBy { it.due }.mapNotNull { card(it) }.take(limit)
        val left = (newPerDay() - all.count { it.active && it.addedDay == today }).coerceAtLeast(0)
        val queued = all.filter { !it.active && it.customRu != null || !it.active && it.favorite }.mapNotNull { card(it) }
        val lv = latest()?.level(Skill.VOCABULARY) ?: Level.A0
        // слова текущего и следующего уровня; проверенные вручную карточки идут первыми
        val fresh = content.words.asSequence().filter { known[it.id]?.active != true }
            .sortedWith(compareBy({ w -> val d = w.level.ordinal - lv.ordinal; if (d < 0) 10 - d else d }, { !it.curated }))
            .map { Card(it.id, it.ru, it.ipa, it, known[it.id] ?: WordProgress(it.id)) }
        return due + (queued.asSequence() + fresh).distinctBy { it.id }.take(minOf(left, limit - due.size).coerceAtLeast(0))
    }

    suspend fun newPerDay() = planner.newWordsPerDay(planInput())

    suspend fun review(card: Card, g: Grade) {
        val cur = dao.word(card.id) ?: card.progress
        val s = Srs.review(cur.srs(), g, today)
        dao.save(cur.with(s).copy(active = true, addedDay = if (cur.active) cur.addedDay else today))
        addXp(Xp.WORD_REVIEW)
        dao.log(AnswerLog(day = today, skill = Skill.VOCABULARY, source = "cards", topicId = null, questionId = "card:${card.id}", prompt = card.id, given = g.name, expected = card.ru, explanation = card.ru, correct = g != Grade.AGAIN, resolved = true))
    }

    suspend fun toggleFavorite(id: String) { val w = dao.word(id) ?: WordProgress(id); dao.save(w.copy(favorite = !w.favorite)) }
    suspend fun addWord(e: DictEntry) {
        val id = content.word(e.word.lowercase())?.id ?: e.word
        val cur = dao.word(id) ?: WordProgress(id)
        dao.save(cur.copy(favorite = true, customRu = if (content.word(id) == null) e.ru.lines().take(2).joinToString("; ") else null, customIpa = e.ipa))
    }

    // ---------- грамматика ----------
    suspend fun lessonDone(id: String) { val t = dao.topic(id) ?: TopicProgress(id); dao.save(t.copy(lessonDone = true, lastDay = today)) }
    /** Тест сдан при 75 % верных ответов. Возвращает true, если тема сдана. */
    suspend fun testDone(id: String, score: Int): Boolean {
        val t = dao.topic(id) ?: TopicProgress(id); val passed = score >= 75
        dao.save(t.copy(bestScore = maxOf(t.bestScore, score), attempts = t.attempts + 1, lastDay = today, passed = t.passed || passed, lessonDone = t.lessonDone && passed))
        if (!passed) replan()
        return passed
    }

    // ---------- дорожка ----------
    /** Записывает итог урока. Возвращает true, если шаг пройден (для проверки нужно 75 %). */
    suspend fun lessonFinished(n: PathNode, score: Int, wrongWords: Set<String>, listened: Boolean = true): Boolean {
        val passed = n.kind != NodeKind.TEST || testDone(n.topicId, score)
        if (!passed) return false
        complete(n.id, when (n.kind) { NodeKind.TEXT -> Skill.READING; NodeKind.AUDIO -> Skill.LISTENING; else -> Skill.GRAMMAR }, score); addXp(Xp.LESSON)
        when (n.kind) {
            // новые слова сразу попадают в интервальное повторение; уже знакомые живут по своему расписанию
            NodeKind.WORDS -> n.words.mapNotNull { id -> (dao.word(id) ?: WordProgress(id)).takeIf { !it.active }?.let { card(it) } }.forEach { review(it, if (it.id in wrongWords) Grade.AGAIN else Grade.GOOD) }
            NodeKind.RULE -> { lessonDone(n.topicId); taskDone(TaskKind.GRAMMAR_LESSON, n.topicId) }
            NodeKind.TEST -> taskDone(TaskKind.GRAMMAR_TEST, n.topicId)
            // тот же текст в разделе «Навыки» и в плане дня тоже считается пройденным
            NodeKind.TEXT -> { complete(n.material!!, Skill.READING, score); taskDone(TaskKind.READING, n.material) }
            NodeKind.AUDIO -> if (listened) { complete(n.material!!, Skill.LISTENING, score); taskDone(TaskKind.LISTENING, n.material) }
            NodeKind.PHRASES -> {}
        }
        return true
    }

    // ---------- диагностика ----------
    suspend fun latest(): DiagnosticReport? = dao.allDiagnostics().lastOrNull()?.let { json.decodeFromString(it.json) }

    suspend fun saveReport(r: DiagnosticReport) {
        dao.add(DiagnosticEntity(day = today, json = json.encodeToString(r)))
        addXp(Xp.DIAGNOSTIC)
        replan()
    }

    /** Дополнительная оценка навыка, который в прошлый раз остался без уровня: обновляет последний отчёт. */
    suspend fun amendReport(r: DiagnosticReport) {
        val last = dao.allDiagnostics().lastOrNull() ?: return saveReport(r)
        dao.update(last.copy(json = json.encodeToString(r))); replan()
    }

    // ---------- план ----------
    suspend fun planInput(): PlanInput {
        val s = settings.flow.first(); val rep = latest(); val topics = dao.allTopics()
        val week = dao.planRange(today - 7, today)
        val passed = topics.filter { it.passed }.map { it.topicId }.toSet()
        val failed = topics.filter { it.attempts > 0 && !it.passed }.map { it.topicId }
        val errors = dao.topicErrors(today - 14).filter { it.n >= 2 }.map { it.topicId }
        return PlanInput(
            today = today, levels = Skill.entries.associateWith { rep?.level(it) },
            weakTopics = (failed + errors + (rep?.let { r -> r.results.flatMap { it.weakTopics } } ?: emptyList()).filter { it !in passed }).distinct(),
            passedTopics = passed, doneRefs = dao.allCompletions().filter { it.score >= 60 }.map { it.refId }.toSet(), minutesPerDay = s.minutes,
            completion = if (week.isEmpty()) null else week.count { it.done }.toDouble() / week.size,
            accuracy = accuracy(), nextDiagnostic = (rep?.date ?: today) + 30,
            anchor = minOf(rep?.date ?: today, today), pendingTest = topics.filter { it.lessonDone && !it.passed }.maxByOrNull { it.lastDay }?.topicId,
            grammarDoneToday = dao.planDay(today).any { it.done && (it.kind == TaskKind.GRAMMAR_LESSON || it.kind == TaskKind.GRAMMAR_TEST) },
        ).let { if (it.nextDiagnostic < today) it.copy(nextDiagnostic = today) else it }
    }

    suspend fun accuracy(): Map<Skill, Double> = dao.accuracy(today - 14).filter { it.total >= 8 }.associate { it.skill to it.ok.toDouble() / it.total }

    /** Перестраивает план с сегодняшнего дня. Выполненные задания сохраняются. */
    suspend fun replan() = planLock.withLock {
        if (latest() == null) return@withLock
        val input = planInput()
        val plan = planner.build(input)
        db.withTransaction {
            val doneToday = dao.planDay(today).filter { it.done }
            dao.dropPlanFrom(today)
            val doneKinds = doneToday.map { it.kind.skill to it.kind }.toSet()
            // сегодня не предлагаем заново то, что уже сделано
            dao.addPlan(plan.filter { t -> t.day > today || (t.kind.skill to t.kind) !in doneKinds }.map { PlanTaskEntity(day = it.day, ord = it.order + if (it.day == today) doneToday.size else 0, kind = it.kind, refId = it.refId, title = it.title, minutes = it.minutes) })
        }
        settings.update { it.copy(planDay = today) }
    }

    /** Раз в день пересчитывает план по свежим результатам. */
    suspend fun dailyReplan() { if (settings.flow.first().planDay != today) replan() }

    suspend fun goals(h: Horizon): List<String> { val i = planInput(); return planner.goals(i, h, dao.planRange(today, today + h.days).map { PlanTask(it.day, it.ord, it.kind, it.refId, it.title, it.minutes, it.done) }) }

    /** Отмечает сегодняшнее задание. Возвращает true, если такое задание было в плане. */
    suspend fun taskDone(kind: TaskKind, refId: String? = null): Boolean {
        val tasks = dao.planDay(today)
        val t = tasks.firstOrNull { !it.done && it.kind == kind && (refId == null || it.refId == refId) }
        if (t == null) { addXp(Xp.TASK_DONE / 2); return false }
        dao.markTask(t.id)
        val dayDone = tasks.all { it.done || it.id == t.id }
        addXp(Xp.TASK_DONE + if (dayDone) Xp.DAY_DONE else 0, 1)
        return true
    }

    // ---------- профиль для ИИ ----------
    suspend fun profile(): LearnerProfile {
        val i = planInput(); val rep = latest(); val act = dao.allActivity()
        return LearnerProfile(
            settings.flow.first().name, rep?.overall ?: Level.A0, i.levels, dao.allTopics().filter { it.lessonDone }.sortedBy { it.lastDay }.mapNotNull { content.topic(it.topicId)?.title },
            i.weakTopics, dao.mistakes(8).map { "${it.prompt.lines().first()} → ${it.given} (верно: ${it.expected})" }, dao.allWords().count { it.active && it.srs().learned }, Streak.current(activeDays(act), today), i.accuracy,
        )
    }

    suspend fun resetAll() { db.clearAllTables(); settings.update { Settings(loaded = true, theme = it.theme) } }
}
