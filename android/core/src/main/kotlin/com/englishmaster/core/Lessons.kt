package com.englishmaster.core

import kotlin.math.ceil
import kotlin.random.Random

/** Шаг дорожки. Раздел дорожки — одна тема грамматики со словами её уровня. */
enum class NodeKind(val titleRu: String, val icon: String) { WORDS("Новые слова", "🗂️"), RULE("Правило", "💡"), TEXT("Чтение", "📖"), AUDIO("Аудирование", "🎧"), PHRASES("Фразы", "💬"), TEST("Проверка", "🏆") }
/** [material] — текст или запись для уроков чтения и аудирования. */
data class PathNode(val id: String, val topicId: String, val kind: NodeKind, val words: List<String> = emptyList(), val material: String? = null)
data class PathUnit(val number: Int, val topic: GrammarTopic, val nodes: List<PathNode>)
enum class NodeStatus { DONE, CURRENT, OPEN, LOCKED }

class LearningPath(content: Content) {
    val units: List<PathUnit> = run {
        var number = 0
        Level.entries.flatMap { lv ->
            val topics = content.grammar.filter { it.level == lv }; val words = content.words.filter { it.level == lv && it.curated }
            val texts = content.reading.filter { it.level == lv }; val audio = content.listening.filter { it.level == lv }
            topics.mapIndexed { i, t ->
                val own = words.filterIndexed { n, _ -> n % topics.size == i }.map { it.id }
                val parts = if (own.isEmpty()) emptyList() else own.chunked(ceil(own.size / ceil(own.size / 6.0)).toInt())
                val w = parts.mapIndexed { n, p -> PathNode("path:${t.id}:w$n", t.id, NodeKind.WORDS, p) }
                fun node(k: NodeKind, m: String? = null) = PathNode("path:${t.id}:${k.name.lowercase()}", t.id, k, material = m)
                val read = texts.getOrNull(i)?.let { node(NodeKind.TEXT, it.id) }; val listen = audio.getOrNull(i)?.let { node(NodeKind.AUDIO, it.id) }
                PathUnit(++number, t, w.take(1) + node(NodeKind.RULE) + listOfNotNull(read) + w.drop(1).take(1) + node(NodeKind.PHRASES) + listOfNotNull(listen) + w.drop(2) + node(NodeKind.TEST))
            }
        }
    }
    private val nodes = units.flatMap { it.nodes }.associateBy { it.id }
    fun node(id: String) = nodes[id]
    fun unit(id: String) = units.firstOrNull { it.topic.id == id }

    /**
     * Разделы уровня, который ученик уже подтвердил ([known]), открыты сразу и не задерживают его.
     * Дальше уроки открываются по одному. Тема, сданная в разделе Grammar, на дорожке тоже считается пройденной.
     */
    fun statuses(done: Set<String>, passedTopics: Set<String>, known: Level?): Map<String, NodeStatus> {
        val out = LinkedHashMap<String, NodeStatus>(); var current = false
        for (u in units) {
            val free = known != null && known != Level.A0 && u.topic.level <= known; var next = false
            for (n in u.nodes) out[n.id] = when {
                n.id in done || u.topic.id in passedTopics -> NodeStatus.DONE
                free -> if (next) NodeStatus.LOCKED else { next = true; NodeStatus.OPEN }
                !current -> { current = true; NodeStatus.CURRENT }
                else -> NodeStatus.LOCKED
            }
        }
        return out
    }
}

/** Текст или запись внутри урока. */
data class Passage(val id: String, val level: Level, val kind: String, val title: String, val titleRu: String, val lines: List<DialogLine>, val glossary: List<Pair2>)

sealed interface Exercise {
    /** Прочитать текст ([listen] = false) или прослушать запись. Без оценки. */
    data class Story(val p: Passage, val listen: Boolean) : Exercise
    /** Знакомство с новым словом: без ответа и оценки. */
    data class Learn(val word: Word) : Exercise
    /** [from] — текст, к которому относится вопрос; [line] — реплика, которую нужно прослушать. */
    data class Choice(val q: Question, val skill: Skill, val options: List<String>, val from: Passage? = null, val line: DialogLine? = null) : Exercise
    /** Собрать предложение из слов: по переводу или на слух. */
    data class Build(val en: String, val ru: String, val bank: List<String>, val listen: Boolean, val voice: String = "F1") : Exercise
    data class Match(val pairs: List<Pair2>, val left: List<String>, val right: List<String>) : Exercise
    data class Dictate(val en: String, val ru: String, val voice: String = "F1") : Exercise
    data class Speak(val en: String, val ru: String) : Exercise

    val graded get() = this !is Learn && this !is Story
    val needsSound get() = this is Dictate || this is Build && listen || this is Story && listen || this is Choice && line != null
}

object Sentences {
    /** Длинная реплика делится на предложения; для каждого есть своя запись (content/build_audio.py, clips). */
    fun clips(l: DialogLine): List<DialogLine> = if (l.text.split(' ').size > 20) l.text.split(Regex("(?<=[.!?])\\s+(?=[A-Z])")).map { l.copy(text = it) } else listOf(l)
    fun tokens(s: String): List<String> = Regex("[\\p{L}\\p{N}]+(?:['’:.,-][\\p{L}\\p{N}]+)*").findAll(s).map { it.value }.toList()
    fun same(a: String, b: String) = tokens(Answers.normalize(a)) == tokens(Answers.normalize(b))
}

class LessonBuilder(private val content: Content) {
    /** Имена, города, дни недели: слова, которые пишутся с заглавной и в середине предложения. */
    private val proper: Set<String> by lazy {
        val all = content.grammar.flatMap { t -> t.examples.map { it.en } } + content.words.filter { it.curated }.map { it.example } + content.reading.flatMap { it.paragraphs }
        all.flatMap { x -> x.split(Regex("(?<=[.!?])\\s+")).flatMap { Sentences.tokens(it).drop(1) } }.toSet().let { inside -> inside.filter { it.first().isUpperCase() && it.replaceFirstChar { c -> c.lowercase() } !in inside }.toSet() } +
            "Monday Tuesday Wednesday Thursday Friday Saturday Sunday January February April June July August September October November December English Russian British American French German Spanish Italian Chinese".split(' ')
    }
    private fun plain(w: String) = if (w in proper || w == "I" || w.startsWith("I'")) w else w.replaceFirstChar { it.lowercase() }
    private fun short(ru: String) = ru.split(';', '(').first().trim()

    private fun sentence(e: Pair2) = e.ru.isNotBlank() && Sentences.tokens(e.en).size in 3..10

    /** Плашки: слова предложения и два-три лишних. Первое слово со строчной буквы, чтобы не подсказывать порядок. */
    fun build(e: Pair2, others: List<String>, listen: Boolean, rnd: Random): Exercise.Build {
        val own = Sentences.tokens(e.en).map(::plain)
        val extra = others.flatMap { Sentences.tokens(it) }.map(::plain).distinctBy { it.lowercase() }.filter { x -> own.none { it.equals(x, true) } }.shuffled(rnd).take(if (own.size <= 4) 2 else 3)
        return Exercise.Build(e.en, e.ru, (own + extra).shuffled(rnd), listen)
    }

    private fun choice(q: Question, s: Skill, rnd: Random) = Exercise.Choice(q, s, q.options.shuffled(rnd))

    fun match(words: List<Word>, rnd: Random): Exercise.Match {
        val p = words.map { Pair2(it.id, short(it.ru)) }.distinctBy { it.ru.lowercase() }.take(5)
        return Exercise.Match(p, p.map { it.en }.shuffled(rnd), p.map { it.ru }.shuffled(rnd))
    }

    /** Пропуск в предложении текста. Фразы [last] уже есть в уроке, они берутся, только если других не хватает. Слова-обманки той же части речи и уровня, в самом тексте их нет. */
    private fun gaps(p: Passage, count: Int, audio: Boolean, rnd: Random, last: Set<String> = emptySet()): List<Exercise.Choice> {
        val inText = p.lines.flatMap { Sentences.tokens(it.text) }.map { it.lowercase() }.toSet(); val used = HashSet<String>()
        return p.lines.flatMapIndexed { i, l -> if (audio) Sentences.clips(l).map { Triple(i, it, it.text) } else l.text.split(Regex("(?<=[.!?])\\s+")).map { Triple(i, l, it) } }.shuffled(rnd).let { it + it.shuffled(rnd) + it.shuffled(rnd) }.sortedBy { it.third in last }.mapNotNull { (i, l, s) ->
            if (Sentences.tokens(s).size < 4) return@mapNotNull null
            val m = Regex("\\b[a-z]{4,}\\b(?!['’-])").findAll(s).filter { m -> m.value !in used && content.word(m.value)?.pos in setOf("n", "v", "adj", "adv") }.toList().shuffled(rnd).maxByOrNull { minOf(content.word(it.value)!!.level, p.level) } ?: return@mapNotNull null
            val w = content.word(m.value)!!
            val wrong = content.words.filter { it.pos == w.pos && it.curated && ' ' !in it.id && it.id !in inText && it.id !in w.synonyms && w.id !in it.synonyms && it.ru != w.ru && it.level <= maxOf(p.level, Level.A1) }.shuffled(rnd).sortedByDescending { it.level }.take(12).shuffled(rnd).take(3).map { it.id }
            if (wrong.size < 3) return@mapNotNull null
            used += w.id; val head = if (audio) "Какое слово пропущено?" else "Вставьте слово из текста"
            val q = Question("path:gap:${p.id}:$i:${w.id}", "$head\n${s.replaceRange(m.range, "_____")}", "choice", listOf(w.id) + wrong, listOf(w.id), "${w.id} — ${w.ru}")
            Exercise.Choice(q, if (audio) Skill.LISTENING else Skill.READING, q.options.shuffled(rnd), if (audio) null else p, if (audio) l else null)
        }.take(count)
    }

    private fun questions(p: Passage, qs: List<Question>, s: Skill, rnd: Random) = qs.map { choice(it, s, rnd).copy(from = p) }

    private fun text(t: ReadingText, rnd: Random): List<Exercise> {
        val p = Passage(t.id, t.level, t.kind, t.title, t.titleRu, t.paragraphs.map { DialogLine("F1", it) }, t.glossary)
        val others = content.reading.filter { it.level == t.level && it.id != t.id }.flatMap { it.glossary }.filter { o -> t.glossary.none { it.ru == o.ru || it.en == o.en } }
        val phrases = t.glossary.shuffled(rnd).take(2).map { g ->
            val o = (t.glossary - g + others.shuffled(rnd)).map { it.en }.distinct().filter { it != g.en }.take(3)
            val q = Question("path:term:${t.id}:${g.en}", "Как это сказать по-английски?\n${g.ru}", "choice", listOf(g.en) + o, listOf(g.en), "${g.en} — ${g.ru}"); choice(q, Skill.VOCABULARY, rnd)
        }
        val q = questions(p, t.questions, Skill.READING, rnd); val g = gaps(p, 3, false, rnd)
        return listOf(Exercise.Story(p, false)) + q.take(2) + phrases.take(1) + g.take(1) + q.drop(2) + phrases.drop(1) + g.drop(1)
    }

    private fun audio(t: ListeningItem, rnd: Random): List<Exercise> {
        val p = Passage(t.id, t.level, t.kind, t.title, t.titleRu, t.lines, emptyList()); val all = t.lines.map { it.text }
        val short = t.lines.flatMap(Sentences::clips).filter { Sentences.tokens(it.text).size in 3..10 }.shuffled(rnd).take(2).map { l -> if (t.level <= Level.A2 || l.text.any { it.isDigit() }) build(Pair2(l.text, ""), all - l.text, true, rnd).copy(voice = l.speaker) else Exercise.Dictate(l.text, "", l.speaker) }
        val q = questions(p, t.questions, Skill.LISTENING, rnd); val g = gaps(p, 5 - short.size, true, rnd, short.map { if (it is Exercise.Build) it.en else (it as Exercise.Dictate).en }.toSet())
        return listOf(Exercise.Story(p, true)) + q + (0 until 5).flatMap { listOfNotNull(g.getOrNull(it), short.getOrNull(it)) }
    }

    /** [known] — слова, которые ученик уже учит: для них знакомство не нужно. */
    fun lesson(n: PathNode, known: Set<String> = emptySet(), rnd: Random = Random.Default): List<Exercise> {
        val t = content.topic(n.topicId)!!; val beginner = t.level <= Level.A1
        fun hear(e: Pair2, others: List<String>) = if (beginner || e.en.any { it.isDigit() }) build(e, others, true, rnd) else Exercise.Dictate(e.en, e.ru)
        val ex = t.examples.filter { sentence(it) }.shuffled(rnd); val exEn = t.examples.map { it.en }
        return when (n.kind) {
            NodeKind.WORDS -> {
                val ws = n.words.mapNotNull { content.word(it) }; val same = content.words.filter { it.level == t.level && it.curated && it.id !in n.words }.shuffled(rnd)
                val samples = ws.map { Pair2(it.example, it.exampleRu) }.filter { sentence(it) }.shuffled(rnd)
                val first = ws.flatMapIndexed { i, w -> listOfNotNull(if (w.id !in known) Exercise.Learn(w) else null, choice(WordQuiz.make(w, content.words, i % 2, rnd), Skill.VOCABULARY, rnd)) }
                val later = buildList {
                    samples.getOrNull(0)?.let { add(build(it, ws.map { w -> w.example }, false, rnd)) }
                    samples.getOrNull(1)?.let { add(hear(it, ws.map { w -> w.example })) }
                    ws.filter { WordQuiz.gap(it) != null }.shuffled(rnd).take(2).forEach { add(choice(WordQuiz.make(it, content.words, 2, rnd), Skill.VOCABULARY, rnd)) }
                    samples.getOrNull(2)?.let { add(build(it, ws.map { w -> w.example }, false, rnd)) }
                }
                first + match(ws + same.take(5 - minOf(5, ws.size)), rnd) + later
            }
            NodeKind.RULE -> {
                val q = t.exercises.map { choice(it, Skill.GRAMMAR, rnd) }
                val b = ex.take(3).map { build(it, exEn, false, rnd) }
                // вопросы и сборка чередуются, чтобы урок не был однообразным
                (0 until maxOf(q.size, b.size * 2)).flatMap { i -> listOfNotNull(q.getOrNull(i), if (i % 2 == 1) b.getOrNull(i / 2) else null) }
            }
            NodeKind.PHRASES -> {
                val u = content.words.filter { it.level == t.level && it.curated && it.exampleRu.isNotBlank() }.map { Pair2(it.example, it.exampleRu) }.filter { sentence(it) }.shuffled(rnd)
                val all = (ex + u).distinctBy { it.en }.take(7)
                all.mapIndexed { i, e -> when (i) { 1, 4 -> hear(e, exEn); 2, 6 -> Exercise.Speak(e.en, e.ru); else -> build(e, exEn + u.take(6).map { it.en }, false, rnd) } } +
                    t.exercises.shuffled(rnd).take(2).map { choice(it, Skill.GRAMMAR, rnd) }
            }
            NodeKind.TEXT -> text(content.reading.first { it.id == n.material }, rnd)
            NodeKind.AUDIO -> audio(content.listening.first { it.id == n.material }, rnd)
            NodeKind.TEST -> t.test.shuffled(rnd).map { choice(it, Skill.GRAMMAR, rnd) }
        }
    }
}

/** Ход урока: ошибки возвращаются в конец очереди, пока ученик не ответит верно. В проверке второй попытки нет. */
data class LessonState(
    val queue: List<Exercise>, val total: Int, val learned: Int, val retry: Boolean,
    val done: Int = 0, val missed: Set<Exercise> = emptySet(), val combo: Int = 0, val bestCombo: Int = 0,
) {
    constructor(all: List<Exercise>, retry: Boolean) : this(all, all.size, all.count { !it.graded }, retry)

    val current get() = queue.firstOrNull()
    val finished get() = queue.isEmpty()
    val progress get() = if (total == 0) 1f else done / total.toFloat()
    val graded get() = total - learned
    val score get() = if (graded <= 0) 0 else (graded - missed.size) * 100 / graded

    fun next(ok: Boolean): LessonState {
        val e = current ?: return this; val rest = queue.drop(1); val back = !ok && retry
        val c = if (!e.graded) combo else if (ok) combo + 1 else 0
        return copy(queue = if (back) rest + e else rest, done = if (back) done else done + 1, missed = if (ok) missed else missed + e, combo = c, bestCombo = maxOf(bestCombo, c))
    }

    /** «Сейчас не могу слушать / говорить»: такие задания убираются без штрафа. */
    fun without(f: (Exercise) -> Boolean): LessonState { val q = queue.filterNot(f); return copy(queue = q, total = total - (queue.size - q.size), missed = missed.filterNot(f).toSet()) }

    /** Без звука: запись превращается в текст, вопросы к ней остаются, задания на слух уходят. */
    fun silent() = without { it.needsSound && it !is Exercise.Story }.let { s -> s.copy(queue = s.queue.map { if (it is Exercise.Story) it.copy(listen = false) else if (it is Exercise.Choice && it.skill == Skill.LISTENING) it.copy(skill = Skill.READING) else it }) }
}
