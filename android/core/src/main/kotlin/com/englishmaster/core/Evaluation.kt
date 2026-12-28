package com.englishmaster.core

import kotlinx.serialization.Serializable
import kotlin.math.roundToInt

@Serializable
data class WritingReview(
    val grammar: Int, val vocabulary: Int, val structure: Int, val task: Int,
    val overall: Int, val words: Int, val issues: List<Issue>, val corrected: String,
    val comments: List<String>, val byAi: Boolean = false,
    /** false — текста недостаточно или он не на английском. */
    val scorable: Boolean = true,
) {
    val passed get() = scorable && overall >= 60 && grammar >= 50 && task >= 60 && vocabulary >= 40 && structure >= 40
}

class WritingEvaluator(private val lex: Lexicon, private val checker: GrammarChecker) {

    fun evaluate(text: String, level: Level, minWords: Int, spoken: Boolean = false): WritingReview {
        val words = Regex("[A-Za-z][A-Za-z']*").findAll(text).map { it.value }.toList()
        val issues = checker.check(text, spoken)
        val comments = ArrayList<String>()
        val cyr = text.count { it in 'а'..'я' || it in 'А'..'Я' }
        val latin = text.count { it in 'a'..'z' || it in 'A'..'Z' }
        val known = words.count { lex.isKnown(it) || it[0].isUpperCase() }
        if (words.size < 4 || cyr > latin / 2 || known < words.size * 0.6)
            return WritingReview(0, 0, 0, 0, 0, words.size, issues, text, listOf("Недостаточно английского текста для оценки. Напишите несколько полных предложений."), scorable = false)

        val sentences = text.split(Regex("[.!?\\n]+")).map { it.trim() }.filter { it.isNotEmpty() }
        val content = words.map { it.lowercase() }.filter { it.length > 2 }
        val distinct = content.toSet()

        // грамматика: взвешенная плотность ошибок
        val weight = issues.sumOf { if (it.kind == "grammar") 1.0 else 0.5 }
        val grammar = (100 - weight / words.size * 100 * 7).roundToInt().coerceIn(0, 100)

        // лексика: доля слов не ниже целевого уровня и разнообразие
        val strong = distinct.count { (lex.level(it)?.ordinal ?: 0) >= (level.ordinal - 1).coerceAtLeast(1) }
        val needed = when (level) { Level.A0, Level.A1 -> 0.15; Level.A2 -> 0.45; Level.B1 -> 0.32; Level.B2 -> 0.22; Level.C1 -> 0.16; Level.C2 -> 0.10 }
        val range = (strong.toDouble() / distinct.size.coerceAtLeast(1) / needed).coerceAtMost(1.0)
        val sample = content.take(100)
        val ttr = if (sample.isEmpty()) 0.0 else sample.toSet().size.toDouble() / sample.size
        val variety = ((ttr - 0.35) / 0.3).coerceIn(0.0, 1.0)
        val vocabulary = (100 * (0.65 * range + 0.35 * variety)).roundToInt()

        // структура: длина предложений, связки, сложные конструкции
        val avg = words.size.toDouble() / sentences.size.coerceAtLeast(1)
        val wantLen = listOf(3.0, 4.5, 7.0, 10.0, 12.5, 14.0, 15.0)[level.ordinal]
        val connectors = connectorWords.count { Regex("\\b$it\\b", RegexOption.IGNORE_CASE).containsMatchIn(text) }
        val wantCon = listOf(0, 1, 2, 4, 6, 8, 8)[level.ordinal]
        val complex = complexPatterns.count { it.containsMatchIn(text) }
        val wantComplex = listOf(0, 0, 1, 2, 4, 5, 6)[level.ordinal]
        fun part(have: Double, want: Double) = if (want <= 0) 1.0 else (have / want).coerceAtMost(1.0)
        val structure = (100 * (0.35 * part(avg, wantLen) + 0.35 * part(connectors.toDouble(), wantCon.toDouble()) + 0.3 * part(complex.toDouble(), wantComplex.toDouble()))).roundToInt()

        val task = (100.0 * words.size / minWords).roundToInt().coerceAtMost(100)
        val overall = (0.4 * grammar + 0.25 * vocabulary + 0.2 * structure + 0.15 * task).roundToInt()

        if (task < 80) comments += "Текст короче задания: ${words.size} из $minWords слов."
        if (avg < wantLen * 0.7) comments += "Предложения очень короткие. Соединяйте мысли словами and, but, because, so."
        if (avg > 30) comments += "Предложения слишком длинные. Разделите их точками."
        if (connectors < wantCon) comments += "Добавьте связки: " + when { level <= Level.A2 -> "because, then, but, so."; level == Level.B1 -> "however, although, for example, firstly."; else -> "furthermore, whereas, consequently, despite." }
        if (variety < 0.4 && words.size > 25) comments += "Слова часто повторяются. Попробуйте синонимы."
        if (range < 0.6 && level >= Level.A2) comments += "Лексика проще целевого уровня $level. Используйте новые слова из карточек."
        if (complex < wantComplex) comments += "Попробуйте более сложные конструкции: Perfect, условные предложения, who / which."
        if (issues.isEmpty()) comments += "Проверка по правилам не нашла ошибок. Она видит типичные ошибки, но не все."
        return WritingReview(grammar, vocabulary, structure, task, overall, words.size, issues, checker.correct(text, issues), comments)
    }

    private companion object {
        val connectorWords = listOf("and", "but", "because", "so", "then", "when", "while", "after", "before", "although", "however", "also", "if", "first", "firstly", "secondly", "finally", "for example", "for instance", "moreover", "furthermore", "therefore", "despite", "whereas", "consequently", "nevertheless", "in conclusion", "to sum up", "on the other hand", "as well as", "since", "unless", "until", "yet")
        val complexPatterns = listOf(
            "\\b(have|has|'ve) (been|[a-z]+(ed|en))\\b", "\\bhad (been|[a-z]+(ed|en))\\b", "\\b(is|are|was|were|be|been) [a-z]+(ed|en)\\b",
            "\\bif\\b.+\\b(would|will|could|might)\\b|\\b(would|will|could)\\b.+\\bif\\b", "\\b(who|which|whose|whom)\\b", "\\b(was|were) [a-z]+ing\\b",
            "\\b(could|might|should|may|would) (have )?[a-z]+", "\\b(more|less) [a-z]+ than\\b|\\b[a-z]+er than\\b", "\\b(although|whereas|despite|unless)\\b",
            "\\b(not only|never have|rarely|had (i|we|he|she|they)|only when)\\b", "\\b(having|being) [a-z]+(ed|en)\\b", "\\bit (is|was|could|can|might) (be )?(argued|said|believed|clear|likely|essential)\\b",
        ).map { Regex(it, setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL)) }
    }
}

@Serializable
data class SpokenWord(val word: String, val start: Double, val end: Double, val conf: Double)

@Serializable
data class SpeechResult(val text: String, val words: List<SpokenWord> = emptyList(), val seconds: Double = 0.0)

enum class WordMark { OK, UNCLEAR, WRONG, MISSING }

@Serializable
data class MarkedWord(val word: String, val mark: String, val heard: String? = null) {
    val state get() = WordMark.valueOf(mark)
}

@Serializable
data class PronunciationReview(val score: Int, val words: List<MarkedWord>, val wpm: Int, val comments: List<String>)

@Serializable
data class SpeakingReview(
    val clarity: Int, val grammar: Int, val fluency: Int, val task: Int, val overall: Int,
    val transcript: String, val issues: List<Issue>, val corrected: String, val comments: List<String>, val scorable: Boolean = true,
) {
    val passed get() = scorable && overall >= 60 && task >= 60
}

/**
 * Оценка речи по результату распознавания. Проверяется понятность: какие слова распознаватель узнал и насколько уверенно.
 * Это не фонетический анализ отдельных звуков.
 */
class SpeakingEvaluator(private val lex: Lexicon, private val writing: WritingEvaluator) {

    fun readAloud(target: String, heard: SpeechResult): PronunciationReview {
        val want = tokens(target); val got = tokens(heard.text)
        val conf = if (heard.words.size == got.size) heard.words.map { it.conf } else List(got.size) { 1.0 }
        val pairs = align(want, got)
        val marks = want.mapIndexed { i, w ->
            val j = pairs[i]
            when {
                j == null -> MarkedWord(w, WordMark.MISSING.name)
                !same(w, got[j]) -> MarkedWord(w, WordMark.WRONG.name, got[j])
                conf[j] < 0.6 -> MarkedWord(w, WordMark.UNCLEAR.name, got[j])
                else -> MarkedWord(w, WordMark.OK.name, got[j])
            }
        }
        val score = if (want.isEmpty()) 0 else (100 * marks.sumOf { when (it.state) { WordMark.OK -> 1.0; WordMark.UNCLEAR -> 0.7; else -> 0.0 } } / want.size).roundToInt()
        val wpm = wpm(got.size, heard)
        val c = ArrayList<String>()
        val bad = marks.filter { it.state == WordMark.WRONG }
        if (bad.isNotEmpty()) c += "Прозвучало иначе: " + bad.take(4).joinToString { "${it.word} → ${it.heard}" } + ". Послушайте образец и повторите эти слова отдельно."
        soundTip(bad + marks.filter { it.state == WordMark.UNCLEAR })?.let { c += it }
        val missing = marks.filter { it.state == WordMark.MISSING }
        if (missing.isNotEmpty()) c += "Не расслышано: " + missing.take(5).joinToString { it.word } + "."
        if (wpm in 1..70 && want.size > 4) c += "Темп медленный ($wpm слов в минуту). Старайтесь говорить фразу целиком."
        if (wpm > 190) c += "Темп очень быстрый. Говорите чуть спокойнее."
        if (score >= 90) c += "Отлично, фраза звучит понятно."
        return PronunciationReview(score, marks, wpm, c)
    }

    fun freeSpeech(heard: SpeechResult, level: Level, minWords: Int, keywords: List<String> = emptyList()): SpeakingReview {
        val text = heard.text.trim()
        val n = tokens(text).size
        if (n < 2) return SpeakingReview(0, 0, 0, 0, 0, text, emptyList(), text, listOf("Речь не распознана. Говорите ближе к микрофону и в тишине."), false)
        val w = writing.evaluate(sentenceCase(text), level, minWords, spoken = true)
        val clarity = if (heard.words.isEmpty()) 75 else (100 * heard.words.map { it.conf }.average()).roundToInt().coerceIn(0, 100)
        val wpm = wpm(n, heard)
        val wantWpm = listOf(40, 50, 65, 80, 95, 110, 120)[level.ordinal]
        val longPauses = heard.words.zipWithNext().count { (a, b) -> b.start - a.end > 1.5 }
        val fluency = if (wpm == 0) 60 else ((100.0 * wpm / wantWpm).coerceAtMost(100.0) - longPauses * 6).roundToInt().coerceIn(0, 100)
        val hit = keywords.isEmpty() || keywords.any { Regex("\\b${Regex.escape(it)}", RegexOption.IGNORE_CASE).containsMatchIn(text) }
        val task = ((100.0 * n / minWords).coerceAtMost(100.0) * if (hit) 1.0 else 0.6).roundToInt()
        val language = if (w.scorable) (w.grammar + w.vocabulary + w.structure) / 3 else if (n < 4) 70 else 30
        val grammar = if (w.scorable) w.grammar else if (n < 4) 80 else 40
        val overall = (0.25 * clarity + 0.3 * language + 0.2 * fluency + 0.25 * task).roundToInt()
        val c = ArrayList<String>()
        if (n < minWords * 0.7) c += "Ответ короткий: $n слов. Попробуйте добавить детали и причину (because…)."
        if (!hit) c += "Возможно, ответ не совсем по теме задания. Посмотрите образец."
        if (longPauses >= 3) c += "Много длинных пауз. Заполняйте их фразами: Well…, Let me think…"
        if (clarity < 65) c += "Часть слов звучала неразборчиво. Говорите медленнее и чётче."
        if (w.scorable) c += w.comments.filter { it.startsWith("Слова часто") || it.startsWith("Лексика") }
        return SpeakingReview(clarity, grammar, fluency, task, overall, text, w.issues, if (w.scorable) w.corrected else text, c)
    }

    private fun soundTip(bad: List<MarkedWord>): String? {
        val w = bad.map { it.word }
        return when {
            w.count { "th" in it } > 0 -> "Звук th: кончик языка между зубами, выдыхайте без голоса (think) или с голосом (this)."
            w.count { it.startsWith("w") } > 0 -> "Звук [w]: округлите губы, как для «у», и сразу переходите к гласной. Это не русское «в»."
            w.count { it.startsWith("h") } > 0 -> "Звук [h] — лёгкий выдох, мягче русского «х»."
            w.count { it.endsWith("ng") } > 0 -> "Окончание -ing: звук [ŋ] произносится в нос, без «г» на конце."
            w.count { it.last() in "dbg" } > 0 -> "Не оглушайте согласные на конце: bad и bat — разные слова."
            else -> null
        }
    }

    private fun wpm(n: Int, r: SpeechResult): Int {
        val sec = if (r.words.size >= 2) r.words.last().end - r.words.first().start else r.seconds
        return if (sec < 0.5) 0 else (n / sec * 60).roundToInt()
    }

    private fun sentenceCase(t: String) = t.replace(Regex("\\bi\\b"), "I").replaceFirstChar { it.uppercase() }

    companion object {
        private val numbers = mapOf("1" to "one", "2" to "two", "3" to "three", "4" to "four", "5" to "five", "6" to "six", "7" to "seven", "8" to "eight", "9" to "nine", "10" to "ten")
        private val homophones = listOf("their there", "to too two", "its it's", "hear here", "for four", "right write", "know no", "by buy bye", "son sun", "one won", "meet meat", "week weak", "see sea", "our hour", "are our", "anna ana", "ok okay").map { it.split(' ').toSet() }

        fun tokens(s: String): List<String> = Answers.normalize(s).replace('-', ' ').split(' ').filter { it.isNotBlank() && it != "—" }.map { numbers[it] ?: it }
        fun same(a: String, b: String) = a == b || homophones.any { a in it && b in it }

        /** Выравнивание по Левенштейну: для каждого слова эталона — индекс услышанного слова или null. */
        fun align(want: List<String>, got: List<String>): Array<Int?> {
            val n = want.size; val m = got.size
            val d = Array(n + 1) { IntArray(m + 1) }
            for (i in 0..n) d[i][0] = i * 2
            for (j in 0..m) d[0][j] = j * 2
            for (i in 1..n) for (j in 1..m)
                d[i][j] = minOf(d[i - 1][j - 1] + if (same(want[i - 1], got[j - 1])) 0 else 3, d[i - 1][j] + 2, d[i][j - 1] + 2)
            val res = arrayOfNulls<Int>(n)
            var i = n; var j = m
            while (i > 0 && j > 0) {
                val sub = if (same(want[i - 1], got[j - 1])) 0 else 3
                when (d[i][j]) {
                    d[i - 1][j - 1] + sub -> { res[i - 1] = j - 1; i--; j-- }
                    d[i - 1][j] + 2 -> i--
                    else -> j--
                }
            }
            return res
        }
    }
}
