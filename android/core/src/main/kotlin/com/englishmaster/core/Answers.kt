package com.englishmaster.core

/** Сравнение ответов ученика: регистр, пунктуация и сокращения не влияют на результат. */
object Answers {
    private val special = mapOf(
        "won't" to "will not", "can't" to "cannot", "shan't" to "shall not", "let's" to "let us",
    )
    private val suffixes = listOf("n't" to " not", "'re" to " are", "'ve" to " have", "'ll" to " will", "'m" to " am")

    fun normalize(raw: String): String {
        var s = raw.lowercase().replace('’', '\'').replace('‘', '\'').replace('`', '\'')
        s = s.replace(Regex("[^\\p{L}\\p{N}'\\s—-]"), " ").trim()
        return s.split(Regex("\\s+")).joinToString(" ") { w ->
            special[w] ?: suffixes.firstOrNull { w.endsWith(it.first) && w.length > it.first.length }
                ?.let { w.removeSuffix(it.first) + it.second } ?: w
        }.replace("can not", "cannot").replace(Regex("\\s+"), " ").trim()
    }

    fun isCorrect(q: Question, answer: String?): Boolean {
        if (answer.isNullOrBlank()) return false
        if (q.isChoice) return answer in q.answers
        val a = normalize(answer)
        return q.answers.any { normalize(it) == a }
    }
}
