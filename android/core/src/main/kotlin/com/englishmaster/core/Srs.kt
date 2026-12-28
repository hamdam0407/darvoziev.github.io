package com.englishmaster.core

import kotlin.math.roundToInt

enum class Grade { AGAIN, HARD, GOOD, EASY }

/** Состояние карточки. due — номер дня (epoch day), когда слово нужно повторить. */
data class SrsState(
    val ease: Double = 2.5, val interval: Int = 0, val reps: Int = 0, val lapses: Int = 0, val due: Long = 0,
) {
    val learned get() = interval >= 7
    val mastered get() = interval >= 30
    val hard get() = lapses >= 3 || (reps > 0 && ease < 1.8)
}

/** Интервальное повторение по алгоритму SM-2 с четырьмя оценками. */
object Srs {
    fun review(s: SrsState, g: Grade, today: Long): SrsState = when (g) {
        Grade.AGAIN -> s.copy(ease = (s.ease - 0.2).coerceAtLeast(1.3), interval = 0, reps = 0, lapses = s.lapses + if (s.reps > 0) 1 else 0, due = today)
        else -> {
            val ease = (s.ease + when (g) { Grade.HARD -> -0.15; Grade.EASY -> 0.15; else -> 0.0 }).coerceIn(1.3, 3.0)
            // если повторили позже срока и вспомнили — засчитываем часть просрочки
            val late = if (s.interval > 0) (today - s.due).coerceAtLeast(0).toInt() else 0
            val next = when (s.reps) {
                0 -> if (g == Grade.EASY) 3 else 1
                1 -> when (g) { Grade.HARD -> 2; Grade.EASY -> 6; else -> 4 }
                else -> {
                    val base = s.interval + late / 2.0
                    val k = when (g) { Grade.HARD -> 1.2; Grade.EASY -> ease * 1.3; else -> ease }
                    (base * k).roundToInt().coerceAtLeast(s.interval + 1)
                }
            }.coerceAtMost(365)
            s.copy(ease = ease, interval = next, reps = s.reps + 1, due = today + next)
        }
    }
}
