package com.englishmaster.core

import java.io.File
import kotlin.random.Random
import kotlin.test.*

private val content by lazy { Content { File("../app/src/main/assets/content/$it").readText() } }
private val checker by lazy { GrammarChecker(content.lexicon) }
private val writing by lazy { WritingEvaluator(content.lexicon, checker) }
private val speaking by lazy { SpeakingEvaluator(content.lexicon, writing) }

class ContentTest {
    @Test fun loads() {
        assertTrue(content.grammar.size >= 45); assertTrue(content.words.size > 2000)
        for (l in Level.entries) {
            assertTrue(content.grammar.any { it.level == l }, "грамматика $l"); assertTrue(content.reading.count { it.level == l } >= 3, "чтение $l")
            assertTrue(content.listening.any { it.level == l }, "аудио $l"); assertTrue(content.writing.any { it.level == l }, "письмо $l")
        }
    }
    @Test fun everyQuestionAcceptsItsOwnAnswerAndRejectsOthers() {
        val qs = content.grammar.flatMap { it.exercises + it.test } + content.reading.flatMap { it.questions } + content.listening.flatMap { it.questions }
        for (q in qs) {
            for (a in q.answers) assertTrue(Answers.isCorrect(q, a), q.id)
            q.options.filter { it !in q.answers }.forEach { assertFalse(Answers.isCorrect(q, it), q.id) }
            assertFalse(Answers.isCorrect(q, "")); assertTrue(q.explanation.isNotBlank())
        }
        assertEquals(qs.size, qs.map { it.id }.toSet().size)
    }
    @Test fun answersIgnoreCaseAndContractions() {
        val q = Question("x", "", "input", answers = listOf("do not know"), explanation = "")
        assertTrue(Answers.isCorrect(q, " Don’t  know. ")); assertFalse(Answers.isCorrect(q, "know"))
        assertTrue(Answers.isCorrect(q.copy(answers = listOf("can't")), "can not"))
    }
}

class DiagnosticTest {
    private fun run(trueLevel: Level, noise: Double, seed: Int): Level {
        val r = Random(seed); val s = DiagnosticEngine(content, r).grammarStaircase()
        while (!s.finished) s.answer(if (s.level <= trueLevel) r.nextDouble() > noise else r.nextDouble() < 0.25)
        return s.confirmed
    }
    @Test fun findsLevelWithoutNoise() = Level.entries.forEach { l -> val s = DiagnosticEngine(content, Random(1)).grammarStaircase(); while (!s.finished) s.answer(s.level <= l); assertEquals(l, s.confirmed) }
    @Test fun rarelyOverestimates() {
        for (l in Level.entries.dropLast(1)) assertTrue((1..400).count { run(l, 0.05, it) > l } < 24, "завышение для $l")
    }
    @Test fun guessingGivesA0() = assertTrue((1..500).count { run(Level.A0, 0.0, it) != Level.A0 } < 25)
    @Test fun neverRepeatsQuestions() {
        val s = DiagnosticEngine(content, Random(3)).grammarStaircase(); val seen = HashSet<String>()
        while (!s.finished) { assertTrue(seen.add(s.current!!.second.id)); s.answer(true) }
        assertEquals(Level.C2, s.confirmed)
    }
    @Test fun vocabularyQuestionsAreValid() {
        for (w in content.words.filter { it.curated }) for (k in 0..2) {
            val q = WordQuiz.make(w, content.words, k, Random(5))
            assertTrue(Answers.isCorrect(q, q.answers[0])); if (q.isChoice) assertEquals(4, q.options.toSet().size, "${w.id} $k ${q.options}")
        }
    }
    @Test fun passageLadder() {
        val l = DiagnosticEngine(content, Random(2)).readingLadder()
        l.submit(4, 4); assertEquals(Level.A1, l.confirmed); l.submit(2, 4); assertFalse(l.finished); assertEquals(Level.A2, l.level); l.submit(1, 4); assertTrue(l.finished); assertEquals(Level.A1, l.confirmed)
    }
    @Test fun reportIsHonest() {
        val e = DiagnosticEngine(content)
        assertEquals(Level.A1, e.overall(listOf(Level.A1, Level.A2, Level.A2, Level.A1, Level.A1, Level.A0)))
        val r = e.report(0, listOf(SkillResult(Skill.GRAMMAR, Level.A1, Confidence.HIGH, 8, 6, weakTopics = listOf("past_simple")), SkillResult(Skill.VOCABULARY, Level.B1, Confidence.HIGH, 9, 9), SkillResult(Skill.SPEAKING, null, Confidence.LOW, 0, 0)))
        assertEquals(Level.A1, r.overall); assertTrue("past_simple" in r.topicsToStudy); assertTrue(r.strengths.any { "Словарный" in it }); assertTrue(r.weaknesses.any { "не оценено" in it })
        assertNull(e.report(0, emptyList()).overall)
    }
}

class GrammarCheckerTest {
    private fun fix(s: String) = checker.correct(s, checker.check(s))
    @Test fun fixesTypicalMistakes() {
        mapOf(
            "He go to school every days." to "He goes to school every day.",
            "I am agree with you." to "I agree with you.",
            "She don't like coffee." to "She doesn't like coffee.",
            "I didn't went there." to "I didn't go there.",
            "I can to swim." to "I can swim.",
            "We was at home." to "We were at home.",
            "I have 25 years." to "I am 25 years old.",
            "This is more better." to "This is better.",
            "I want go home." to "I want to go home.",
            "She is an teacher." to "She is a teacher.",
            "It took a hour." to "It took an hour.",
            "He is at a university." to "He is at a university.",
            "I need an advice." to "I need some advice.",
            "I listen music." to "I listen to music.",
            "i like tea." to "I like tea.",
            "If he will come, I will be happy." to "If he comes, I will be happy.",
            "I have went to London." to "I have gone to London.",
            "I live here for five years." to "I have lived here for five years.",
            "I dont know this langauge." to null,
            "I enjoy to read books." to "I enjoy reading books.",
            "She told that I am intrested in art." to null,
            "He have two brothers." to "He has two brothers.",
            "I saw him yesterday and he was happy." to "I saw him yesterday and he was happy.",
            "I don't know nothing." to "I don't know anything.",
            "I have seen him yesterday." to "I saw him yesterday.",
        ).forEach { (a, b) -> if (b != null) assertEquals(b, fix(a)) else assertNotEquals(a, fix(a)) }
    }
    @Test fun correctPhrasesStayUntouched() {
        for (s in listOf("You're welcome.", "The bridge in front of you was built in 1462.")) assertEquals(emptyList(), checker.check(s), s)
        assertEquals("You're welcome.", fix("Your welcome.")); assertEquals("You were late.", fix("You was late."))
    }
    @Test fun noFalsePositivesOnCourseTexts() {
        val texts = content.reading.map { it.id to it.paragraphs.joinToString(" ") } + content.writing.map { it.id to it.model } +
            content.listening.map { it.id to it.lines.joinToString(" ") { l -> l.text } } + content.words.filter { it.curated }.map { it.id to it.example } +
            content.grammar.flatMap { t -> t.examples.map { t.id to it.en } } + content.speaking.scenarios.flatMap { s -> s.turns.flatMap { t -> t.samples.map { s.id to it } + (s.id to t.ai) } }
        val bad = texts.flatMap { (id, t) -> checker.check(t).map { "$id: «${it.wrong}» → ${it.suggestion} (${it.message})" } }
        println("Ложные срабатывания: ${bad.size}\n" + bad.joinToString("\n"))
        assertTrue(bad.size <= 5)
    }
}

class EvaluationTest {
    @Test fun modelAnswersPassAtTheirLevel() = content.writing.forEach { t -> val r = writing.evaluate(t.model, t.level, t.minWords); assertTrue(r.passed, "${t.id}: $r") }
    @Test fun weakTextFailsHighLevel() {
        val r = writing.evaluate("I like my city. It is big. I go to the park. The park is nice. I like it very much. It is good.", Level.B1, 100)
        assertFalse(r.passed)
        assertFalse(writing.evaluate("asdf qwer zxcv tyui ghjk", Level.A1, 10).scorable)
        assertFalse(writing.evaluate("Меня зовут Иван и я живу в Москве", Level.A1, 10).scorable)
        assertFalse(writing.evaluate("He go shop yesterday and she dont like. They was happy much people informations in monday.", Level.A2, 15).passed)
    }
    @Test fun readAloud() {
        val ok = speaking.readAloud("I don't have any brothers.", SpeechResult("i do not have any brothers"))
        assertEquals(100, ok.score)
        val bad = speaking.readAloud("I think it is good", SpeechResult("i sink it good"))
        assertEquals(WordMark.WRONG, bad.words[1].state); assertEquals(WordMark.MISSING, bad.words[3].state); assertEquals(60, bad.score)
        assertTrue(bad.comments.any { "th" in it })
        assertEquals(0, speaking.readAloud("Hello there", SpeechResult("")).score)
    }
    @Test fun freeSpeech() {
        val w = "my name is anna and i am from russia i live in a big city with my family".split(" ")
        val s = SpeechResult(w.joinToString(" "), w.mapIndexed { i, x -> SpokenWord(x, i * .5, i * .5 + .4, .95) }, 9.0)
        val r = speaking.freeSpeech(s, Level.A1, 5); assertTrue(r.passed, "$r"); assertTrue(r.issues.isEmpty(), "${r.issues}")
        assertFalse(speaking.freeSpeech(s, Level.B2, 45).passed); assertFalse(speaking.freeSpeech(SpeechResult(""), Level.A1, 5).scorable)
    }
}

class PlanTest {
    private val levels = mapOf(Skill.GRAMMAR to Level.A1, Skill.VOCABULARY to Level.A2, Skill.READING to Level.A2, Skill.LISTENING to Level.A1, Skill.WRITING to Level.A1, Skill.SPEAKING to Level.A0)
    private val input = PlanInput(100, levels, weakTopics = listOf("past_simple", "to_be"))
    private val p = Planner(content)
    @Test fun everyDayHasTasksWithRealReferences() {
        val plan = p.build(input); assertEquals(365, plan.map { it.day }.toSet().size)
        for (t in plan) when (t.kind) {
            TaskKind.GRAMMAR_LESSON, TaskKind.GRAMMAR_TEST -> assertNotNull(content.topic(t.refId))
            TaskKind.READING -> assertTrue(content.reading.any { it.id == t.refId }); TaskKind.LISTENING -> assertTrue(content.listening.any { it.id == t.refId })
            TaskKind.WRITING -> assertTrue(content.writing.any { it.id == t.refId }); TaskKind.SPEAKING_DIALOG -> assertTrue(content.speaking.scenarios.any { it.id == t.refId })
            else -> {}
        }
        assertEquals("to_be", plan.first().refId); assertEquals(12, plan.count { it.kind == TaskKind.DIAGNOSTIC })
        plan.groupBy { it.day }.filter { d -> d.value.none { it.kind == TaskKind.DIAGNOSTIC } }.forEach { (d, t) -> assertTrue(t.sumOf { it.minutes } in 35..55, "день $d: $t") }
        println(plan.take(12).joinToString("\n")); Horizon.entries.forEach { println("${it.titleRu}: ${p.goals(input, it, plan)}") }
    }
    @Test fun weakSkillGetsMoreTime() {
        fun speak(i: PlanInput) = p.build(i, 60).count { it.kind.skill == Skill.SPEAKING }
        assertTrue(speak(input) > speak(input.copy(levels = levels + (Skill.SPEAKING to Level.B2))))
    }
    @Test fun adaptsToPaceAndProgress() {
        assertTrue(p.load(input.copy(completion = 0.2)) < p.load(input))
        assertNotEquals("to_be", p.build(input.copy(weakTopics = emptyList(), passedTopics = setOf("to_be")), 1).first().refId)
        for (m in listOf(10, 15, 30, 60, 90, 120)) p.build(input.copy(minutesPerDay = m), 30).groupBy { it.day }.values.first().let { assertTrue(it.sumOf { t -> t.minutes } in m - 5..m + 10, "$m: $it") }
    }
}

class SrsTest {
    @Test fun intervalsGrowAndReset() {
        var s = SrsState(); var day = 0L; val iv = ArrayList<Int>()
        repeat(6) { s = Srs.review(s, Grade.GOOD, day); iv += s.interval; day = s.due }
        assertEquals(iv.sorted(), iv); assertTrue(s.mastered)
        val f = Srs.review(s, Grade.AGAIN, day); assertEquals(day, f.due); assertEquals(1, f.lapses); assertTrue(f.ease < s.ease)
    }
    @Test fun streakAndXp() {
        assertEquals(3, Streak.current(setOf(8, 9, 10), 10)); assertEquals(2, Streak.current(setOf(8, 9), 10)); assertEquals(0, Streak.current(setOf(7), 10)); assertEquals(3, Streak.best(setOf(1, 2, 3, 7)))
        assertEquals(1, Xp.level(99)); assertEquals(2, Xp.level(100)); assertEquals(3, Xp.level(300)); for (l in 1..50) assertEquals(l, Xp.level(Xp.floor(l)))
    }
}

class TutorTest {
    private val prof = LearnerProfile("Аня", Level.A1, mapOf(Skill.GRAMMAR to Level.A1), listOf("To be"), listOf("past_simple"), emptyList(), 10, 2)
    private val t = OfflineTutor(content, checker) { if (it == "house") "дом" else null }
    @Test fun offlineReplies() {
        assertEquals("present_perfect_intro", t.reply(TutorMode.TEACHER, "объясни present perfect", prof).topicId)
        assertTrue("goes" in t.reply(TutorMode.TEACHER, "He go to school", prof).text)
        assertTrue("дом" in t.reply(TutorMode.TRANSLATOR, "house", prof).text); assertTrue("house" in t.reply(TutorMode.TRANSLATOR, "дом", prof).text)
        assertNotNull(t.reply(TutorMode.EXAMINER, "", prof).question); assertTrue("Past Simple" in t.reply(TutorMode.ANALYST, "", prof).text)
    }
    @Test fun promptsAndParsing() {
        TutorMode.entries.forEach { assertTrue("A1" in Prompts.system(it, prof)) }
        val local = writing.evaluate("He go to school every day with his friends.", Level.A1, 5)
        val r = Prompts.parseWriting("Sure! {\"grammar\":70,\"vocabulary\":60,\"structure\":60,\"task\":90,\"corrected\":\"He goes\",\"issues\":[{\"wrong\":\"go\",\"right\":\"goes\",\"why\":\"he\"}],\"comments\":[\"ок\"]} done", "He go to school every day with his friends.", local)!!
        assertTrue(r.byAi); assertEquals("goes", r.issues[0].suggestion); assertNull(Prompts.parseWriting("no json", "x", local))
        val bad = Prompts.parseWriting("{\"grammar\":20,\"vocabulary\":20,\"structure\":20,\"task\":20,\"corrected\":\"Он ходит\",\"issues\":[{\"wrong\":\"go\",\"right\":\"ходит\"}]}", "He go to school every day with his friends.", local)!!
        assertEquals(local.grammar, bad.grammar); assertEquals(local.corrected, bad.corrected); assertEquals("goes", bad.issues[0].suggestion)
    }
}

class LessonTest {
    private val path = LearningPath(content); private val builder = LessonBuilder(content)

    @Test fun pathCoversTheCourse() {
        assertEquals(content.grammar.size, path.units.size)
        assertEquals(content.words.count { it.curated }, path.units.flatMap { u -> u.nodes.flatMap { it.words } }.distinct().size)
        path.units.forEach { u -> assertTrue(u.nodes.size in 6..11, u.topic.id); assertEquals(NodeKind.TEST, u.nodes.last().kind) }
        // в каждом разделе есть свой текст и своя запись, ни один материал не потерян
        assertEquals(content.reading.sortedBy { it.level }.map { it.id }, path.units.map { u -> u.nodes.single { it.kind == NodeKind.TEXT }.material }); assertEquals(content.listening.sortedBy { it.level }.map { it.id }, path.units.map { u -> u.nodes.single { it.kind == NodeKind.AUDIO }.material })
        println("уроков на дорожке: ${path.units.sumOf { it.nodes.size }}")
    }

    @Test fun everyLessonCanBeCompleted() {
        val kinds = HashSet<String>()
        for (u in path.units) for (n in u.nodes) repeat(3) { seed ->
            val l = builder.lesson(n, rnd = Random(seed)); assertTrue(l.count { it.graded } >= if (n.kind == NodeKind.TEST) 4 else 5, "${n.id}: ${l.size}"); assertTrue(l.size <= 22, "${n.id}: ${l.size}")
            for (e in l) { kinds += e::class.simpleName!!
                when (e) {
                    is Exercise.Build -> { val left = e.bank.map { it.lowercase() }.toMutableList(); for (t in Sentences.tokens(e.en)) assertTrue(left.remove(t.lowercase()), "$t: $e"); assertTrue(Sentences.same(Sentences.tokens(e.en).joinToString(" "), e.en)); assertTrue(left.size in 1..3, "$e"); assertTrue(e.ru.isNotBlank() || e.listen) }
                    is Exercise.Match -> { assertEquals(5, e.pairs.size, n.id); assertEquals(5, e.right.toSet().size) }
                    is Exercise.Dictate -> assertTrue(Sentences.same(e.en.lowercase().trimEnd('.', '?', '!'), e.en))
                    is Exercise.Choice -> { assertTrue(!e.q.isChoice || e.options.count { it in e.q.answers } == 1, "$e"); assertEquals(e.options.size, e.options.toSet().size, "$e"); if (e.q.id.startsWith("path:")) assertEquals(4, e.options.size) }
                    else -> {}
                } }
        }
        assertEquals(setOf("Learn", "Choice", "Build", "Match", "Dictate", "Speak", "Story"), kinds)
        assertTrue("what" in builder.build(Pair2("What is your name?", "Как вас зовут?"), listOf("She is here."), false, Random(1)).bank); assertTrue("Monday" in builder.build(Pair2("Monday is fine.", "Понедельник подойдёт."), listOf("She is here."), false, Random(1)).bank)
        // все предложения уроков: какие первые слова остались с заглавной
        println("с заглавной: " + (content.grammar.flatMap { it.examples } + content.words.filter { it.curated }.map { Pair2(it.example, it.exampleRu) }).filter { Sentences.tokens(it.en).size > 1 }.mapNotNull { e -> val f = Sentences.tokens(e.en).first(); f.takeIf { it in builder.build(e, emptyList(), false, Random(1)).bank } }.toSortedSet())
        println(builder.build(Pair2("Anna lives in London.", "Анна живёт в Лондоне."), listOf("She has two cats."), false, Random(1)).bank)
    }

    @Test fun storyLessons() {
        for (u in path.units) for (k in listOf(NodeKind.TEXT, NodeKind.AUDIO)) repeat(5) { seed ->
            val l = builder.lesson(u.nodes.single { it.kind == k }, rnd = Random(seed)); assertTrue(l.first() is Exercise.Story); assertTrue(l.size in 8..11, "${u.topic.id} $k ${l.size}")
            assertTrue(l.filterIsInstance<Exercise.Choice>().filter { it.q.id.startsWith("path:gap") }.all { "_____" in it.q.prompt })
            if (k == NodeKind.AUDIO) { val s = LessonState(l, true).silent(); assertTrue(s.queue.none { it.needsSound }); assertTrue(s.queue.count { it.graded } >= 3); assertEquals(s.queue.size, s.total); assertTrue(s.queue.filterIsInstance<Exercise.Choice>().all { it.skill == Skill.READING }) }
            val heard = l.filter { it.needsSound }.mapNotNull { when (it) { is Exercise.Build -> it.en; is Exercise.Dictate -> it.en; is Exercise.Choice -> it.line?.text; else -> null } }
            if (u.topic.level >= Level.A2) assertTrue(heard.size - heard.toSet().size <= 1, "${u.topic.id}: $heard")
            if (seed == 0 && u.number % 7 == 1) l.filterIsInstance<Exercise.Choice>().filter { it.q.id.startsWith("path:") }.forEach { println("${u.topic.level} ${it.q.prompt.replace('\n', ' ')} ${it.options} = ${it.q.answers}") }
        }
    }
    /** Каждая фраза, которую урок может произнести, лежит в приложении готовой записью. */
    @Test fun everyLineHasARecording() {
        val dir = File("../app/src/main/assets/audio").list()!!.toSet()
        val md = java.security.MessageDigest.getInstance("SHA-1"); fun name(v: String, s: String) = md.digest("$v|$s".toByteArray()).joinToString("") { "%02x".format(it) }.take(16) + ".ogg"
        content.reading.forEach { t -> t.paragraphs.forEach { assertTrue(name("F1", it) in dir, "${t.id}: $it") } }; content.listening.forEach { t -> t.lines.flatMap { listOf(it) + Sentences.clips(it) }.forEach { assertTrue(name(it.speaker, it.text) in dir, "${t.id}: ${it.text}") } }
    }

    @Test fun lessonsOpenOneByOne() {
        val first = path.units[0].nodes
        val a = path.statuses(emptySet(), emptySet(), Level.A0); assertEquals(1, a.values.count { it != NodeStatus.LOCKED }); assertEquals(NodeStatus.CURRENT, a[first[0].id])
        val b = path.statuses(setOf(first[0].id), emptySet(), null); assertEquals(NodeStatus.CURRENT, b[first[1].id])
        val c = path.statuses(emptySet(), emptySet(), Level.A2); val cur = c.entries.single { it.value == NodeStatus.CURRENT }.key; assertEquals(Level.B1, path.units.first { u -> u.nodes.any { it.id == cur } }.topic.level); assertEquals(NodeStatus.OPEN, c[first[0].id])
        val d = path.statuses(emptySet(), setOf(path.units[0].topic.id), Level.A0); assertEquals(NodeStatus.CURRENT, d[path.units[1].nodes[0].id])
    }

    @Test fun mistakesComeBackAndCountOnce() {
        val e = builder.lesson(path.units[3].nodes.first { it.kind == NodeKind.RULE }, rnd = Random(1)); var s = LessonState(e, true); val bad = s.current
        s = s.next(false).next(true).next(true); assertEquals(2, s.combo); assertEquals(bad, s.queue.last()); assertEquals(2, s.done)
        s = s.next(false); while (!s.finished) s = s.next(true)
        assertEquals((e.size - 2) * 100 / e.size, s.score); assertEquals(1f, s.progress)
        val quiet = LessonState(builder.lesson(path.units[20].nodes.first { it.kind == NodeKind.PHRASES }, rnd = Random(2)), true).without { it.needsSound || it is Exercise.Speak }
        assertTrue(quiet.queue.none { it.needsSound }); assertEquals(quiet.queue.size, quiet.total)
        var t = LessonState(builder.lesson(path.units[0].nodes.last()), false); while (!t.finished) t = t.next(false); assertEquals(0, t.score)
    }
}
