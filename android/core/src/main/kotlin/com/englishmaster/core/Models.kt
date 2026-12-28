package com.englishmaster.core

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/** Уровни CEFR. A0 означает, что уровень A1 ещё не подтверждён. */
enum class Level(val titleRu: String, val titleEn: String) {
    A0("абсолютный начинающий", "Starter"),
    A1("начальный", "Beginner"),
    A2("элементарный", "Elementary"),
    B1("средний", "Intermediate"),
    B2("выше среднего", "Upper-Intermediate"),
    C1("продвинутый", "Advanced"),
    C2("профессиональный", "Proficiency");

    fun next(): Level = entries[(ordinal + 1).coerceAtMost(entries.lastIndex)]
    fun prev(): Level = entries[(ordinal - 1).coerceAtLeast(0)]
}

enum class Skill(val titleRu: String, val titleEn: String) {
    GRAMMAR("Грамматика", "Grammar"),
    VOCABULARY("Словарный запас", "Vocabulary"),
    READING("Чтение", "Reading"),
    LISTENING("Аудирование", "Listening"),
    WRITING("Письмо", "Writing"),
    SPEAKING("Говорение", "Speaking"),
}

@Serializable
data class Question(
    val id: String,
    val prompt: String,
    val type: String,
    val options: List<String> = emptyList(),
    val answers: List<String>,
    val explanation: String,
) {
    val isChoice get() = type == "choice"
}

@Serializable data class Pair2(val en: String, val ru: String)

@Serializable
data class GrammarTopic(
    val id: String, val level: Level, val title: String, val titleRu: String,
    val explanation: List<String>, val rules: List<String>, val examples: List<Pair2>,
    val exercises: List<Question>, val test: List<Question>,
)

@Serializable
data class Word(
    val id: String, val level: Level, val theme: String, val pos: String, val ru: String, val ipa: String,
    val example: String, val exampleRu: String = "", val synonyms: List<String> = emptyList(),
    val antonyms: List<String> = emptyList(), val source: String = "course",
) {
    /** Карточка проверена вручную (а не собрана автоматически из словарей). */
    val curated get() = source == "course"
    val posRu get() = when (pos) {
        "n" -> "сущ."; "v" -> "глаг."; "adj" -> "прил."; "adv" -> "нареч."; "prep" -> "предлог"
        "conj" -> "союз"; "phr" -> "выражение"; "num" -> "числ."; "int" -> "междом."; else -> pos
    }
}

@Serializable
data class ReadingText(
    val id: String, val level: Level, val kind: String, val title: String, val titleRu: String,
    val paragraphs: List<String>, val glossary: List<Pair2>, val questions: List<Question>,
) {
    val wordCount get() = paragraphs.sumOf { it.split(' ').size }
}

@Serializable data class DialogLine(val speaker: String, val text: String)

@Serializable
data class ListeningItem(
    val id: String, val level: Level, val kind: String, val title: String, val titleRu: String,
    val lines: List<DialogLine>, val questions: List<Question>,
)

@Serializable
data class SpeakingTurn(val ai: String, val task: String, val samples: List<String>, val keywords: List<String>)

@Serializable
data class Scenario(
    val id: String, val level: Level, val titleRu: String, val title: String, val icon: String,
    val role: String, val turns: List<SpeakingTurn>,
)

@Serializable data class Drill(val level: Level, val en: String, val ru: String)
@Serializable data class OpenQuestion(val level: Level, val en: String, val ru: String, val minWords: Int)
@Serializable data class SpeakingContent(val scenarios: List<Scenario>, val drills: List<Drill>, val questions: List<OpenQuestion>)

@Serializable
data class WritingTask(
    val id: String, val level: Level, val kind: String, val titleRu: String, val task: String,
    val minWords: Int, val focus: String, val useful: List<String>, val model: String,
)

/** Весь учебный контент. [read] возвращает содержимое файла по имени. */
class Content(read: (String) -> String) {
    private val json = Json { ignoreUnknownKeys = true }
    val grammar: List<GrammarTopic> = json.decodeFromString<List<GrammarTopic>>(read("grammar.json")).sortedBy { it.level }
    val words: List<Word> = json.decodeFromString(read("words.json"))
    val reading: List<ReadingText> = json.decodeFromString(read("reading.json"))
    val listening: List<ListeningItem> = json.decodeFromString(read("listening.json"))
    val speaking: SpeakingContent = json.decodeFromString(read("speaking.json"))
    val writing: List<WritingTask> = json.decodeFromString(read("writing.json"))
    val lexicon: Lexicon = Lexicon.parse(read("wordlist.txt"))

    private val topicById = grammar.associateBy { it.id }
    private val wordById = words.associateBy { it.id }
    fun topic(id: String) = topicById[id]
    fun word(id: String) = wordById[id]
}
