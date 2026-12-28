package com.englishmaster.core

import kotlinx.serialization.Serializable
import kotlin.random.Random

/**
 * Адаптивная «лестница»: проверка начинается с A1 и поднимается, пока уровень подтверждается.
 *
 * Уровень засчитан: 3 верных из 3, либо не менее 4 из 5. Провален — при двух ошибках.
 * При пяти вопросах с 4 вариантами шанс случайно «угадать» уровень около 2 %.
 */
class Staircase<T>(
    private val pick: (Level) -> T?,
    private val levels: List<Level> = Level.entries.drop(1),
) {
    private var idx = 0
    private var right = 0
    private var wrong = 0
    var confirmed: Level = Level.A0; private set
    var asked = 0; private set
    var finished = false; private set
    /** На уровне выше подтверждённого было хотя бы 3 верных ответа — результат пограничный. */
    var borderline = false; private set
    var current: T? = null; private set
    val level: Level get() = levels[idx.coerceAtMost(levels.lastIndex)]

    init { advance() }

    fun answer(correct: Boolean) {
        check(!finished)
        asked++
        if (correct) right++ else wrong++
        when {
            (right >= 3 && wrong == 0) || right >= 4 -> { confirmed = level; idx++; right = 0; wrong = 0; if (idx > levels.lastIndex) finished = true }
            wrong >= 2 -> { finished = true; borderline = right >= 3 }
        }
        advance()
    }

    private fun advance() {
        current = if (finished) null else pick(level)
        if (current == null) finished = true
    }
}

/** Оценка по текстам и аудио: один материал — один блок вопросов. */
class PassageLadder<T>(private val pick: (Level) -> T?, private val levels: List<Level> = Level.entries.drop(1)) {
    private var idx = 0
    private var retried = false
    var confirmed: Level = Level.A0; private set
    var asked = 0; private set
    var finished = false; private set
    var borderline = false; private set
    var current: T? = null; private set
    val level: Level get() = levels[idx.coerceAtMost(levels.lastIndex)]

    init { load() }

    /** Засчитано при 75 % верных (при трёх вопросах — все три); ровно половина — вторая попытка на другом материале. */
    fun submit(correct: Int, total: Int) {
        check(!finished)
        asked += total
        val passed = if (total <= 3) correct == total else correct * 4 >= total * 3
        when {
            passed -> { confirmed = level; retried = false; idx++; if (idx > levels.lastIndex) finished = true }
            !retried && correct * 2 >= total -> { retried = true; borderline = true }
            else -> finished = true
        }
        load()
    }

    private fun load() {
        current = if (finished) null else pick(level)
        if (current == null) finished = true
    }
}

@Serializable
enum class Confidence(val titleRu: String) { HIGH("высокая"), MEDIUM("средняя"), LOW("предварительная") }

@Serializable
data class SkillResult(
    val skill: Skill,
    /** null — навык не удалось достоверно оценить. */
    val level: Level?,
    val confidence: Confidence,
    val asked: Int,
    val correct: Int,
    val notes: List<String> = emptyList(),
    val weakTopics: List<String> = emptyList(),
)

@Serializable
data class DiagnosticReport(
    val date: Long,
    val results: List<SkillResult>,
    val overall: Level?,
    val strengths: List<String>,
    val weaknesses: List<String>,
    val frequentErrors: List<String>,
    val topicsToStudy: List<String>,
    val recommendations: List<String>,
    val wordsLearned: Int = 0,
    val tasksDone: Int = 0,
) {
    fun level(s: Skill): Level? = results.firstOrNull { it.skill == s }?.level
}

class DiagnosticEngine(private val content: Content, private val rnd: Random = Random.Default) {

    /** Вопросы берутся из тестов грамматических тем, поэтому каждая ошибка указывает на конкретную тему. */
    fun grammarStaircase(avoid: Set<String> = emptySet()): Staircase<Pair<GrammarTopic, Question>> {
        val pools = Level.entries.associateWith { lv ->
            // A0-темы проверяются вместе с A1
            content.grammar.filter { it.level == lv || (lv == Level.A1 && it.level == Level.A0 && it.id == "to_be") }
                .shuffled(rnd).flatMap { t -> t.test.map { t to it } }.shuffled(rnd).sortedBy { it.second.id in avoid }.toMutableList()
        }
        val used = HashSet<String>()
        return Staircase({ lv ->
            val pool = pools.getValue(lv)
            val i = pool.indexOfFirst { it.first.id !in used }.let { if (it < 0) 0 else it }
            pool.getOrNull(i)?.also { used += it.first.id; pool.removeAt(i) }
        })
    }

    fun vocabularyStaircase(avoid: Set<String> = emptySet()): Staircase<Question> {
        val pools = Level.entries.associateWith { lv -> content.words.filter { it.level == lv && it.curated }.shuffled(rnd).sortedBy { it.id in avoid }.toMutableList() }
        var n = 0
        return Staircase({ lv -> pools.getValue(lv).removeFirstOrNull()?.let { WordQuiz.make(it, content.words, n++ % 3, rnd) } })
    }

    fun readingLadder(used: Set<String> = emptySet()) = PassageLadder(passagePicker(content.reading, used, { it.level }, { it.id }))
    fun listeningLadder(used: Set<String> = emptySet()) = PassageLadder(passagePicker(content.listening, used, { it.level }, { it.id }))

    private fun <T> passagePicker(all: List<T>, used: Set<String>, level: (T) -> Level, id: (T) -> String): (Level) -> T? {
        val pool = all.shuffled(rnd).sortedBy { id(it) in used }.toMutableList()
        return { lv -> pool.firstOrNull { level(it) == lv }?.also { pool.remove(it) } }
    }

    fun report(date: Long, results: List<SkillResult>, mistakes: List<String> = emptyList(), wordsLearned: Int = 0, tasksDone: Int = 0): DiagnosticReport {
        val rated = results.filter { it.level != null }
        val overall = overall(rated.map { it.level!! })
        val base = overall?.ordinal ?: 0
        val strong = rated.filter { it.level!!.ordinal > base }.sortedByDescending { it.level }
        val weakest = rated.minOfOrNull { it.level!!.ordinal }
        val weak = rated.filter { it.level!!.ordinal < base || (it.level.ordinal == weakest && strong.isNotEmpty()) }.sortedBy { it.level }

        val g = results.firstOrNull { it.skill == Skill.GRAMMAR }
        val wrongTopics = (g?.weakTopics ?: emptyList()) + results.filter { it.skill != Skill.GRAMMAR }.flatMap { it.weakTopics }
        val target = (g?.level ?: overall ?: Level.A0).next()
        val topics = (wrongTopics + content.grammar.filter { it.level == target || (it.level < target && g?.level == Level.A0) }.map { it.id })
            .distinct().mapNotNull { content.topic(it) }.sortedBy { it.level }.map { it.id }

        return DiagnosticReport(
            date, results, overall,
            strengths = strong.map { "${it.skill.titleRu}: ${it.level} — выше общего уровня" }
                .ifEmpty { if (rated.isEmpty()) emptyList() else listOf("Навыки развиты ровно: ни один не отстаёт сильно") },
            weaknesses = weak.map { "${it.skill.titleRu}: ${it.level}" } + results.filter { it.level == null }.map { "${it.skill.titleRu}: не оценено" },
            frequentErrors = (wrongTopics.distinct().mapNotNull { content.topic(it)?.let { t -> "${t.title} — ${t.titleRu}" } } + mistakes).distinct().take(10),
            topicsToStudy = topics,
            recommendations = recommendations(overall, rated, results),
            wordsLearned = wordsLearned, tasksDone = tasksDone,
        )
    }

    /** Нижняя медиана: половина навыков не ниже этого уровня. Один сильный навык не завышает итог. */
    fun overall(levels: List<Level>): Level? = levels.sorted().let { if (it.isEmpty()) null else it[(it.size - 1) / 2] }

    private fun recommendations(overall: Level?, rated: List<SkillResult>, all: List<SkillResult>): List<String> {
        val out = ArrayList<String>()
        rated.minByOrNull { it.level!! }?.let { w ->
            out += when (w.skill) {
                Skill.GRAMMAR -> "Начните с грамматики: проходите одну тему за два дня и обязательно сдавайте тест."
                Skill.VOCABULARY -> "Каждый день открывайте карточки: 10 минут повторения важнее, чем час раз в неделю."
                Skill.READING -> "Читайте по одному тексту своего уровня через день и нажимайте на незнакомые слова."
                Skill.LISTENING -> "Слушайте аудио дважды: сначала без текста, затем с текстом, и повторяйте фразы вслух."
                Skill.WRITING -> "Пишите 3–5 предложений каждый день и разбирайте каждую исправленную ошибку."
                Skill.SPEAKING -> "Говорите вслух каждый день хотя бы 5 минут: читайте фразы и проходите диалоги."
            }
        }
        if (overall != null && overall <= Level.A1) out += "Сейчас главное — база: глагол to be, Present Simple и 300 самых частых слов."
        if (overall == Level.A2 || overall == Level.B1) out += "Переходите от отдельных фраз к связной речи: рассказывайте о прошедшем дне на английском."
        if (overall != null && overall >= Level.B2) out += "Работайте над точностью: синонимы, связки, интонация и стиль."
        if (all.any { it.level == null }) out += "Пройдите дополнительные задания по навыкам без оценки — без них программа менее точна."
        if (all.any { it.level != null && it.confidence == Confidence.LOW }) out += "Письмо и речь оценены автоматически по правилам. Для более точной оценки подключите ИИ-модель в настройках."
        out += "Через 30 дней приложение предложит повторную диагностику и обновит программу."
        return out
    }
}

/** Генерация заданий по словам. */
object WordQuiz {
    fun make(w: Word, all: List<Word>, kind: Int, rnd: Random): Question {
        val same = all.filter { it.id != w.id && it.pos == w.pos && it.curated && it.ru != w.ru && it.id !in w.synonyms && w.id !in it.synonyms }
        val near = same.filter { kotlin.math.abs(it.level.ordinal - w.level.ordinal) <= 1 }.ifEmpty { same }.shuffled(rnd).take(3)
        val pool = if (near.size == 3) near else (near + all.filter { it.id != w.id && it.curated && it.ru != w.ru }.shuffled(rnd)).distinct().take(3)
        val expl = "${w.id} [${w.ipa}] — ${w.ru}. ${w.example}" + if (w.exampleRu.isNotEmpty()) " (${w.exampleRu})" else ""
        val gap = gap(w)
        return when {
            kind == 1 -> Question("wq_${w.id}_1", "Как по-английски: «${w.ru}»?", "choice", listOf(w.id) + pool.map { it.id }, listOf(w.id), expl)
            kind == 2 && gap != null -> {
                val hint = gap.second.first() + "_".repeat(gap.second.length - 1)
                Question("wq_${w.id}_2", "${gap.first}\n${if (w.exampleRu.isNotEmpty()) w.exampleRu else w.ru}\nВпишите слово: $hint", "input", emptyList(), listOf(gap.second), expl)
            }
            else -> Question("wq_${w.id}_0", "Что значит «${w.id}»?", "choice", listOf(w.ru) + pool.map { it.ru }, listOf(w.ru), expl)
        }
    }

    /** Пример с пропуском и пропущенная форма слова. */
    fun gap(w: Word): Pair<String, String>? {
        if (' ' in w.id) return null
        val m = Regex("[A-Za-z']+").findAll(w.example).firstOrNull { m -> m.value.lowercase().let { it == w.id || w.id in Lexicon.lemmas(it) } } ?: return null
        return w.example.replaceRange(m.range, "_____") to m.value.lowercase()
    }
}
