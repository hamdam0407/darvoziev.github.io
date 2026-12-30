package com.englishmaster.core

import kotlin.math.sqrt

object Xp {
    const val CORRECT = 5
    const val WORD_REVIEW = 2
    const val LESSON = 10
    const val TASK_DONE = 20
    const val DAY_DONE = 50
    const val DIAGNOSTIC = 100

    /** Уровень n начинается с 50·n·(n−1) XP: 0, 100, 300, 600, 1000… */
    fun level(xp: Int): Int = ((1 + sqrt(1 + xp / 12.5)) / 2).toInt().coerceAtLeast(1)
    fun floor(level: Int) = 50 * level * (level - 1)
}

object Streak {
    /** Текущая серия: дни подряд, заканчивая сегодня или вчера. */
    fun current(activeDays: Set<Long>, today: Long): Int {
        var d = if (today in activeDays) today else today - 1
        var n = 0
        while (d in activeDays) { n++; d-- }
        return n
    }

    fun best(activeDays: Set<Long>): Int {
        var best = 0; var run = 0; var prev = Long.MIN_VALUE
        for (d in activeDays.sorted()) { run = if (d == prev + 1) run + 1 else 1; prev = d; best = maxOf(best, run) }
        return best
    }
}

data class Stats(
    val xp: Int = 0, val bestStreak: Int = 0, val wordsLearned: Int = 0, val tasksDone: Int = 0, val topicsPassed: Int = 0,
    val textsRead: Int = 0, val audiosDone: Int = 0, val speakingDone: Int = 0, val writingsDone: Int = 0, val diagnostics: Int = 0,
    val correct: Int = 0, val answered: Int = 0, val skillsImproved: Int = 0,
    val lessons: Int = 0, val perfectLessons: Int = 0,
)

data class Achievement(val id: String, val icon: String, val title: String, val description: String, val target: Int, val value: (Stats) -> Int) {
    fun progress(s: Stats) = value(s).coerceAtMost(target)
    fun unlocked(s: Stats) = value(s) >= target
}

object Achievements {
    val all = listOf(
        Achievement("diag1", "🧭", "Точка отсчёта", "Пройти первую диагностику", 1) { it.diagnostics },
        Achievement("streak3", "🔥", "Разгон", "Заниматься 3 дня подряд", 3) { it.bestStreak },
        Achievement("streak7", "🔥", "Неделя без пропусков", "Заниматься 7 дней подряд", 7) { it.bestStreak },
        Achievement("streak30", "🏆", "Железная привычка", "Заниматься 30 дней подряд", 30) { it.bestStreak },
        Achievement("path1", "🐾", "Первый шаг", "Пройти первый урок на дорожке", 1) { it.lessons },
        Achievement("path25", "🥾", "В пути", "Пройти 25 уроков", 25) { it.lessons },
        Achievement("path100", "🗺️", "Путешественник", "Пройти 100 уроков", 100) { it.lessons },
        Achievement("perfect10", "💎", "Без единой ошибки", "Пройти 10 уроков без ошибок", 10) { it.perfectLessons },
        Achievement("words50", "📗", "Первые 50 слов", "Выучить 50 слов", 50) { it.wordsLearned },
        Achievement("words300", "📚", "Словарный запас", "Выучить 300 слов", 300) { it.wordsLearned },
        Achievement("words1000", "🎓", "Тысяча слов", "Выучить 1000 слов", 1000) { it.wordsLearned },
        Achievement("topic1", "✏️", "Первое правило", "Сдать тест по одной теме", 1) { it.topicsPassed },
        Achievement("topic10", "📐", "Система", "Сдать тесты по 10 темам", 10) { it.topicsPassed },
        Achievement("topic30", "🏛️", "Грамматик", "Сдать тесты по 30 темам", 30) { it.topicsPassed },
        Achievement("read5", "📖", "Читатель", "Прочитать 5 текстов", 5) { it.textsRead },
        Achievement("listen5", "🎧", "Хороший слух", "Пройти 5 аудио", 5) { it.audiosDone },
        Achievement("speak5", "🎙️", "Голос", "Выполнить 5 разговорных заданий", 5) { it.speakingDone },
        Achievement("write5", "📝", "Автор", "Написать 5 текстов", 5) { it.writingsDone },
        Achievement("improve1", "📈", "Рост подтверждён", "Повысить уровень любого навыка на повторной диагностике", 1) { it.skillsImproved },
        Achievement("correct500", "🎯", "Точность", "Дать 500 верных ответов", 500) { it.correct },
    )
}
