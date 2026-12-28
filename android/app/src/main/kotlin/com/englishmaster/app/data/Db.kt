package com.englishmaster.app.data

import androidx.room.*
import com.englishmaster.core.*
import kotlinx.coroutines.flow.Flow

@Entity(tableName = "word_progress")
data class WordProgress(
    @PrimaryKey val wordId: String,
    val ease: Double = 2.5, val interval: Int = 0, val reps: Int = 0, val lapses: Int = 0, val due: Long = 0,
    /** Слово уже показано ученику и участвует в повторении. */
    val active: Boolean = false, val addedDay: Long = 0, val favorite: Boolean = false,
    /** Для слов, добавленных из словаря и отсутствующих в курсе. */
    val customRu: String? = null, val customIpa: String? = null,
) {
    fun srs() = SrsState(ease, interval, reps, lapses, due)
    fun with(s: SrsState) = copy(ease = s.ease, interval = s.interval, reps = s.reps, lapses = s.lapses, due = s.due)
}

@Entity(tableName = "topic_progress")
data class TopicProgress(@PrimaryKey val topicId: String, val lessonDone: Boolean = false, val bestScore: Int = 0, val attempts: Int = 0, val lastDay: Long = 0, val passed: Boolean = false)

@Entity(tableName = "answer_log", indices = [Index("day"), Index("topicId")])
data class AnswerLog(
    @PrimaryKey(autoGenerate = true) val id: Long = 0, val day: Long, val skill: Skill, val source: String, val topicId: String?,
    val questionId: String, val prompt: String, val given: String, val expected: String, val explanation: String, val correct: Boolean,
    /** Ошибка исправлена в «Работе над ошибками». */
    val resolved: Boolean = false,
)

@Entity(tableName = "plan_task", indices = [Index("day")])
data class PlanTaskEntity(@PrimaryKey(autoGenerate = true) val id: Long = 0, val day: Long, val ord: Int, val kind: TaskKind, val refId: String, val title: String, val minutes: Int, val done: Boolean = false)

@Entity(tableName = "diagnostic") data class DiagnosticEntity(@PrimaryKey(autoGenerate = true) val id: Long = 0, val day: Long, val json: String)
@Entity(tableName = "activity") data class ActivityDay(@PrimaryKey val day: Long, val xp: Int = 0, val seconds: Int = 0, val tasks: Int = 0)
@Entity(tableName = "chat", indices = [Index("mode")]) data class ChatEntity(@PrimaryKey(autoGenerate = true) val id: Long = 0, val mode: String, val role: String, val text: String, val time: Long)

/** Выполненные тексты, аудио, диалоги и письменные работы. */
@Entity(tableName = "completion", indices = [Index("refId")])
data class Completion(@PrimaryKey(autoGenerate = true) val id: Long = 0, val refId: String, val skill: Skill, val score: Int, val day: Long, val text: String = "", val json: String = "")

data class SkillAccuracy(val skill: Skill, val total: Int, val ok: Int)
data class TopicErrors(val topicId: String, val n: Int)

@Dao
interface StudyDao {
    // слова
    @Query("SELECT * FROM word_progress") fun words(): Flow<List<WordProgress>>
    @Query("SELECT * FROM word_progress") suspend fun allWords(): List<WordProgress>
    @Query("SELECT * FROM word_progress WHERE wordId = :id") suspend fun word(id: String): WordProgress?
    @Upsert suspend fun save(w: WordProgress)
    // темы
    @Query("SELECT * FROM topic_progress") fun topics(): Flow<List<TopicProgress>>
    @Query("SELECT * FROM topic_progress") suspend fun allTopics(): List<TopicProgress>
    @Query("SELECT * FROM topic_progress WHERE topicId = :id") suspend fun topic(id: String): TopicProgress?
    @Upsert suspend fun save(t: TopicProgress)
    // ответы
    @Insert suspend fun log(a: AnswerLog)
    @Query("SELECT * FROM answer_log WHERE correct = 0 AND resolved = 0 AND expected != '' AND source != 'diagnostic' ORDER BY id DESC LIMIT :n") suspend fun mistakes(n: Int): List<AnswerLog>
    @Query("SELECT COUNT(DISTINCT questionId) FROM answer_log WHERE correct = 0 AND resolved = 0 AND expected != '' AND source != 'diagnostic'") fun mistakeCount(): Flow<Int>
    @Query("UPDATE answer_log SET resolved = 1 WHERE questionId = :q") suspend fun resolve(q: String)
    @Query("SELECT skill, COUNT(*) AS total, SUM(correct) AS ok FROM answer_log WHERE day >= :from GROUP BY skill") suspend fun accuracy(from: Long): List<SkillAccuracy>
    @Query("SELECT topicId, COUNT(*) AS n FROM answer_log WHERE correct = 0 AND resolved = 0 AND topicId IS NOT NULL AND day >= :from GROUP BY topicId ORDER BY n DESC") suspend fun topicErrors(from: Long): List<TopicErrors>
    @Query("SELECT COUNT(*) FROM answer_log") fun answered(): Flow<Int>
    @Query("SELECT COUNT(*) FROM answer_log WHERE correct = 1") fun correct(): Flow<Int>
    @Query("SELECT DISTINCT questionId FROM answer_log WHERE source = 'diagnostic'") suspend fun diagnosticQuestions(): List<String>
    // план
    @Query("SELECT * FROM plan_task ORDER BY day, ord") fun plan(): Flow<List<PlanTaskEntity>>
    @Query("SELECT * FROM plan_task WHERE day = :day ORDER BY ord") suspend fun planDay(day: Long): List<PlanTaskEntity>
    @Query("SELECT * FROM plan_task WHERE day >= :a AND day < :b") suspend fun planRange(a: Long, b: Long): List<PlanTaskEntity>
    @Query("DELETE FROM plan_task WHERE day >= :day AND done = 0") suspend fun dropPlanFrom(day: Long)
    @Insert suspend fun addPlan(t: List<PlanTaskEntity>)
    @Query("UPDATE plan_task SET done = 1 WHERE id = :id") suspend fun markTask(id: Long)
    // диагностика
    @Query("SELECT * FROM diagnostic ORDER BY id") fun diagnostics(): Flow<List<DiagnosticEntity>>
    @Query("SELECT * FROM diagnostic ORDER BY id") suspend fun allDiagnostics(): List<DiagnosticEntity>
    @Insert suspend fun add(d: DiagnosticEntity): Long
    @Update suspend fun update(d: DiagnosticEntity)
    // активность
    @Query("SELECT * FROM activity ORDER BY day") fun activity(): Flow<List<ActivityDay>>
    @Query("SELECT * FROM activity ORDER BY day") suspend fun allActivity(): List<ActivityDay>
    @Query("INSERT OR IGNORE INTO activity(day, xp, seconds, tasks) VALUES(:day, 0, 0, 0)") suspend fun ensureDay(day: Long)
    @Query("UPDATE activity SET xp = xp + :xp, seconds = seconds + :sec, tasks = tasks + :tasks WHERE day = :day") suspend fun bumpDay(day: Long, xp: Int, sec: Int, tasks: Int)
    // без «ON CONFLICT DO UPDATE»: SQLite в Android 8–10 его не знает
    @Transaction suspend fun addActivity(day: Long, xp: Int, sec: Int, tasks: Int) { ensureDay(day); bumpDay(day, xp, sec, tasks) }
    // чат
    @Query("SELECT * FROM chat WHERE mode = :mode ORDER BY id") fun chat(mode: String): Flow<List<ChatEntity>>
    @Query("SELECT * FROM (SELECT * FROM chat WHERE mode = :mode ORDER BY id DESC LIMIT :n) ORDER BY id") suspend fun chatTail(mode: String, n: Int): List<ChatEntity>
    @Insert suspend fun add(c: ChatEntity)
    @Query("DELETE FROM chat WHERE mode = :mode") suspend fun clearChat(mode: String)
    // выполненное
    @Insert suspend fun add(c: Completion)
    @Query("SELECT * FROM completion ORDER BY id") fun completions(): Flow<List<Completion>>
    @Query("SELECT * FROM completion ORDER BY id") suspend fun allCompletions(): List<Completion>
}

@Database(
    entities = [WordProgress::class, TopicProgress::class, AnswerLog::class, PlanTaskEntity::class, DiagnosticEntity::class, ActivityDay::class, ChatEntity::class, Completion::class],
    version = 1, exportSchema = true,
)
abstract class StudyDb : RoomDatabase() { abstract fun dao(): StudyDao }
