package com.englishmaster.app

import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.englishmaster.app.data.*
import com.englishmaster.app.ui.quizItems
import com.englishmaster.core.*
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class RepositoryTest {
    private val app = ApplicationProvider.getApplicationContext<App>()
    private val c = app.container
    private var day = 20_000L
    private val repo = Repository(Room.inMemoryDatabaseBuilder(app, StudyDb::class.java).build(), c.settings, c.content) { day }

    private fun report(l: Level, date: Long = day) = c.engine.report(date, Skill.entries.map { SkillResult(it, if (it == Skill.SPEAKING) null else l, Confidence.MEDIUM, 10, 7, weakTopics = if (it == Skill.GRAMMAR) listOf("present_simple") else emptyList()) }, listOf("he go → he goes"), 0, 0)

    @Test fun `no plan before diagnostics`() = runBlocking {
        repo.replan(); assertTrue(repo.dao.planDay(day).isEmpty())
        repo.saveReport(report(Level.A1)); assertTrue(repo.dao.planDay(day).size >= 3)
        assertTrue(repo.dao.planRange(day, day + 400).maxOf { it.day } >= day + 360)
        Horizon.entries.forEach { h -> assertTrue("$h", repo.goals(h).isNotEmpty()) }
    }

    @Test fun `two months of study`() = runBlocking {
        val start = day; repo.saveReport(report(Level.A1)); var diagnosticSeen = false; val kinds = HashMap<TaskKind, Int>()
        repeat(62) {
            repo.dailyReplan()
            for (t in repo.dao.planDay(day).onEach { kinds.merge(it.kind, 1, Int::plus) }) when (t.kind) {
                TaskKind.VOCAB -> { repo.session().forEach { k -> repo.review(k, Grade.GOOD) }; assertTrue(repo.session().isEmpty()); repo.taskDone(t.kind) }
                TaskKind.GRAMMAR_LESSON -> { assertNotNull(t.refId, c.content.topic(t.refId)); repo.lessonDone(t.refId); repo.taskDone(t.kind, t.refId) }
                TaskKind.GRAMMAR_TEST -> { assertTrue(repo.testDone(t.refId, 90)); repo.taskDone(t.kind, t.refId) }
                TaskKind.READING -> { assertTrue(t.refId, c.content.reading.any { it.id == t.refId }); repo.complete(t.refId, Skill.READING, 80); repo.taskDone(t.kind, t.refId) }
                TaskKind.LISTENING -> { assertTrue(t.refId, c.content.listening.any { it.id == t.refId }); repo.complete(t.refId, Skill.LISTENING, 80); repo.taskDone(t.kind, t.refId) }
                TaskKind.WRITING -> { assertTrue(t.refId, c.content.writing.any { it.id == t.refId }); repo.taskDone(t.kind, t.refId) }
                TaskKind.SPEAKING_DIALOG -> { assertTrue(t.refId, c.content.speaking.scenarios.any { it.id == t.refId }); repo.taskDone(t.kind, t.refId) }
                TaskKind.DIAGNOSTIC -> { diagnosticSeen = true; assertTrue("${day - start}", day - start >= 30); repo.saveReport(report(Level.A2)); repo.taskDone(t.kind) }
                else -> repo.taskDone(t.kind)
            }
            day++
        }
        assertTrue(diagnosticSeen)
        println(kinds); TaskKind.entries.forEach { assertTrue("$it: $kinds", (kinds[it] ?: 0) >= if (it == TaskKind.DIAGNOSTIC) 1 else 4) }
        val s = repo.stats.first()
        assertTrue("слов ${s.wordsLearned}", s.wordsLearned > 100); assertEquals(62, s.bestStreak); assertTrue("тем ${s.topicsPassed}", s.topicsPassed > 8); assertEquals(5, s.skillsImproved)
        assertTrue(repo.reports.first().size >= 2)
    }

    @Test fun `failed test brings the topic back and mistakes can be fixed`() = runBlocking {
        repo.saveReport(report(Level.A2)); val t = c.content.grammar.first { it.level == Level.A2 }; val q = t.test.first()
        assertFalse(repo.testDone(t.id, 40)); repo.answer(Skill.GRAMMAR, "topic", t.id, q, "wrong", false)
        assertTrue(t.id in repo.planInput().weakTopics); assertTrue(repo.dao.planRange(day, day + 8).any { it.refId == t.id })
        assertEquals(1, repo.dao.mistakeCount().first())
        repo.answer(Skill.GRAMMAR, "mistakes", t.id, q, q.answers.first(), true); assertEquals(0, repo.dao.mistakeCount().first())
    }

    @Test fun `forgotten word returns tomorrow and dictionary words can be learned`() = runBlocking {
        repo.saveReport(report(Level.B1)); val k = repo.session().first(); repo.review(k, Grade.AGAIN); repo.review(k, Grade.GOOD)
        val e = c.dictionary.find("windmill")!!; repo.addWord(e); day++
        val s = repo.session(); assertTrue(s.any { it.id == k.id }); assertEquals(e.word, s.first { it.word == null }.id)
        assertTrue(c.dictionary.find("children")!!.ru.contains("ребёнок") || c.dictionary.find("children")!!.ru.contains("дети")); assertTrue(c.dictionary.search("яблоко").any { it.word == "apple" })
    }

    @Test fun `every quiz has questions`() = runBlocking {
        c.repo.saveReport(report(Level.A1, c.repo.today))
        assertTrue(quizItems(c, "checkpoint", "week").size >= 10); c.content.grammar.forEach { assertTrue(it.id, quizItems(c, "topic", it.id).size >= 4) }; assertTrue(quizItems(c, "mistakes", "all").isEmpty())
    }
}
