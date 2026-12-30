package com.englishmaster.core

import kotlinx.serialization.Serializable

@Serializable
data class Issue(
    val start: Int, val end: Int, val wrong: String, val suggestion: String?,
    val message: String, val kind: String, val topicId: String? = null,
)

/**
 * Офлайн-проверка типичных ошибок русскоязычных учеников.
 * Это набор точных правил, а не полноценный разбор: он находит частые ошибки, но не все.
 */
class GrammarChecker(private val lex: Lexicon) {

    private class Rule(
        pattern: String, val message: String, val topic: String?, val kind: String = "grammar",
        val fix: (MatchResult) -> String?,
    ) {
        val re = Regex(pattern, RegexOption.IGNORE_CASE)
    }

    fun check(text: String, spoken: Boolean = false): List<Issue> {
        val t = text.replace('’', '\'')
        val found = ArrayList<Issue>()
        for (r in rules) for (m in r.re.findAll(t)) {
            val fix = r.fix(m) ?: continue
            if (fix == m.value) continue
            found += Issue(m.range.first, m.range.last + 1, m.value, matchCase(m.value, fix), r.message, r.kind, r.topic)
        }
        articleSound(t, found)
        thirdPerson(t, found)
        if (!spoken) { orthography(t, found); spelling(t, found) }
        // пересекающиеся замечания: оставляем первое (правила важнее орфографии)
        val out = ArrayList<Issue>()
        for (i in found) if (out.none { it.start < i.end && i.start < it.end }) out += i
        return out.sortedBy { it.start }
    }

    fun correct(text: String, issues: List<Issue>): String {
        val sb = StringBuilder(text)
        for (i in issues.sortedByDescending { it.start }) if (i.suggestion != null) sb.replace(i.start, i.end, i.suggestion)
        return sb.toString().replace(Regex(" {2,}"), " ").trim()
    }

    private fun matchCase(src: String, fix: String) =
        if (src.firstOrNull()?.isUpperCase() == true) fix.replaceFirstChar { it.uppercase() } else fix

    private fun articleSound(t: String, out: MutableList<Issue>) {
        for (m in Regex("\\b(a|an) ([A-Za-z']+)", RegexOption.IGNORE_CASE).findAll(t)) {
            val art = m.groupValues[1]; val w = m.groupValues[2].lowercase()
            if (art == "A" && m.range.first > 0 && t[m.range.first - 1] !in " \n\"(") continue
            if (w.length < 2) continue
            val vowel = when {
                w.startsWith("hour") || w.startsWith("honest") || w.startsWith("honour") || w.startsWith("heir") -> true
                Regex("^(uni([^mn]|$)|use|usu|euro|one\\b|once|ute|ubiq|unanim)").containsMatchIn(w) -> false
                else -> w[0] in "aeiou"
            }
            val right = if (vowel) "an" else "a"
            if (!art.equals(right, true)) out += Issue(
                m.range.first, m.range.first + art.length, art, matchCase(art, right),
                "Перед ${if (vowel) "гласным" else "согласным"} звуком нужен артикль $right: $right $w.", "grammar", "articles_basic",
            )
        }
    }

    /** he go → he goes; работает только когда местоимение стоит в начале предложения или после союза. */
    private fun thirdPerson(t: String, out: MutableList<Issue>) {
        val re = Regex("(?:^|[.!?;,\\n]\\s*|\\b(?:and|but|because|so|that|when|usually|if)\\s+)(he|she|it)\\s+((?:always|usually|often|sometimes|never|also|really)\\s+)?([a-z]+)\\b", RegexOption.IGNORE_CASE)
        for (m in re.findAll(t)) {
            val g = m.groups[3]!!; val v = g.value.lowercase()
            if (v !in commonVerbs) continue
            val before = t.substring(0, m.range.first).takeLast(40).lowercase()
            if (Regex("(suggest|recommend|insist|demand|essential|vital|important|propose|make|let|help|watch|saw|see)\\w*[^.]*$").containsMatchIn(before)) continue
            out += Issue(g.range.first, g.range.last + 1, g.value, thirdForm(v), "После he, she, it в Present Simple к глаголу добавляем -s.", "grammar", "present_simple")
        }
        val plural = Regex("(?:^|[.!?;,\\n]\\s*|\\b(?:and|but|because|so|that|when)\\s+)(I|we|they)\\s+((?:always|usually|often|sometimes|never|also|really)\\s+)?([a-z]+)\\b", RegexOption.IGNORE_CASE)
        for (m in plural.findAll(t)) {
            val g = m.groups[3]!!; val v = g.value.lowercase()
            val base = commonVerbs.firstOrNull { thirdForm(it) == v } ?: continue
            out += Issue(g.range.first, g.range.last + 1, g.value, base, "Окончание -s бывает только с he, she, it. С ${m.groupValues[1]} — начальная форма.", "grammar", "present_simple")
        }
    }

    private fun orthography(t: String, out: MutableList<Issue>) {
        for (m in Regex("(?<![A-Za-z.'])i(?=('m|'ve|'ll|'d)?(\\s|[,?!]|$))").findAll(t))
            out += Issue(m.range.first, m.range.first + 1, "i", "I", "Местоимение I всегда пишется с большой буквы.", "spelling", "pronouns")
        for (m in Regex("(?:^|[.!?]\\s+)([a-z])([a-z']*)").findAll(t)) {
            val g = m.groups[1]!!; if (g.value == "i" && m.groupValues[2].isEmpty()) continue
            if (m.range.first >= 3 && Regex("(e\\.g|i\\.e|etc|p\\.m|a\\.m|mr|mrs|dr)\\.\\s*$", RegexOption.IGNORE_CASE).containsMatchIn(t.substring(0, g.range.first))) continue
            out += Issue(g.range.first, g.range.first + 1, g.value, g.value.uppercase(), "Предложение начинается с большой буквы.", "spelling")
        }
        for (m in Regex("\\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday|january|february|april|june|july|august|september|october|november|december|english|russian|russia|america|london|moscow)\\b").findAll(t))
            out += Issue(m.range.first, m.range.last + 1, m.value, m.value.replaceFirstChar { it.uppercase() }, "Дни недели, месяцы, языки и географические названия пишутся с большой буквы.", "spelling")
        val trimmed = t.trimEnd()
        if (trimmed.length > 8 && trimmed.last().isLetterOrDigit() && trimmed.substringAfterLast('\n').split(Regex("[.!?]")).last().trim().split(' ').let { it.size >= 5 || (trimmed.none { c -> c in ".!?" } && it.size >= 3) })
            out += Issue(trimmed.length, trimmed.length, "", ".", "В конце предложения нужна точка.", "spelling")
    }

    private fun spelling(t: String, out: MutableList<Issue>) {
        for (m in Regex("[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ']*").findAll(t)) {
            val w = m.value
            if (w.length < 3 || w.any { it == '\'' || it > 'z' }) continue
            val sentenceStart = Regex("(^|[.!?\\n]\\s*)$").containsMatchIn(t.substring(0, m.range.first))
            if (w[0].isUpperCase() && (!sentenceStart || w.all { it.isUpperCase() })) continue // имена, сокращения
            if (lex.isKnown(w)) continue
            val s = lex.suggest(w)
            if (w[0].isUpperCase() && s == null) continue
            out += Issue(m.range.first, m.range.last + 1, w, s?.let { matchCase(w, it) }, if (s != null) "Возможно, опечатка: $s." else "Такого слова нет в словаре. Проверьте написание.", "spelling")
        }
    }

    companion object {
        private val commonVerbs = ("go do have want like love need know think work live play eat drink write speak say see come get make take give " +
            "study learn help look use watch listen sleep walk run buy sell pay cook clean wash wear feel start finish begin stop try call ask " +
            "answer tell show open close drive swim sing dance teach travel visit stay wait meet enjoy hate prefer understand remember forget believe " +
            "hope agree happen rain snow seem mean spend save bring send leave arrive move change grow become keep turn follow smoke").split(' ')

        private val pastToBase = mapOf(
            "went" to "go", "saw" to "see", "bought" to "buy", "ate" to "eat", "drank" to "drink", "took" to "take", "gave" to "give",
            "came" to "come", "got" to "get", "made" to "make", "said" to "say", "told" to "tell", "thought" to "think", "found" to "find",
            "left" to "leave", "knew" to "know", "wrote" to "write", "spoke" to "speak", "understood" to "understand", "slept" to "sleep",
            "had" to "have", "did" to "do", "met" to "meet", "wanted" to "want", "liked" to "like", "worked" to "work", "lived" to "live",
            "played" to "play", "watched" to "watch", "visited" to "visit", "called" to "call", "started" to "start", "finished" to "finish",
            "goes" to "go", "likes" to "like", "wants" to "want", "works" to "work", "lives" to "live", "has" to "have", "does" to "do",
            "knows" to "know", "speaks" to "speak", "eats" to "eat", "plays" to "play", "needs" to "need", "was" to "be", "sold" to "sell",
            "lost" to "lose", "felt" to "feel", "paid" to "pay", "sent" to "send", "heard" to "hear", "began" to "begin", "ran" to "run",
        )
        private val pastAlt = pastToBase.keys.joinToString("|")
        private val ing = mapOf("making" to "make", "going" to "go", "doing" to "do", "having" to "have")
        private const val UNCOUNT = "informations|advices|furnitures|homeworks|luggages|knowledges|moneys|equipments|newses|weathers"

        private val rules: List<Rule> = listOf(
            Rule("\\bI is\\b", "С местоимением I употребляется am.", "to_be") { "I am" },
            Rule("\\bI are\\b", "С местоимением I употребляется am.", "to_be") { "I am" },
            Rule("(?<=^|[.!?,;\\n] |[.!?,;\\n]|that |but |because |so |when |if )(he|she|it) (are|am)\\b", "С he, she, it употребляется is.", "to_be") { "${it.groupValues[1]} is" },
            Rule("(?<!\\b(?:of|to|for|with|from|about|behind|near|than) )\\b(we|you|they) (is|am)\\b", "С we, you, they употребляется are.", "to_be") { "${it.groupValues[1]} are" },
            Rule("(?<!\\b(?:of|to|for|with|from|about|behind|near|than) )\\b(we|you|they) was\\b", "С we, you, they в прошедшем времени — were.", "past_to_be") { "${it.groupValues[1]} were" },
            Rule("(?<!if )(?<!wish )(?<!though )\\b(I|he|she|it) were\\b", "С I, he, she, it в прошедшем времени — was.", "past_to_be") { "${it.groupValues[1]} was" },
            Rule("\\bI (am|'m) (agree|disagree|like|want|know|think|have|need|understand|live|go)\\b", "Agree, like, want и другие глаголы не требуют am: просто I agree.", "present_simple") { "I ${it.groupValues[2]}" },
            Rule("\\b(I'm) (agree|disagree|like|want|know|think|have|need|understand|live)\\b", "Перед обычным глаголом am не нужен.", "present_simple") { "I ${it.groupValues[2]}" },
            Rule("\\bI have (\\d+|ten|twenty|thirty|forty|fifty) years( old)?\\b(?! of)", "Возраст выражается глаголом to be: I am … years old.", "to_be") { "I am ${it.groupValues[1]} years old" },
            Rule("\\b(he|she) has (\\d+|ten|twenty|thirty|forty|fifty) years( old)?\\b(?! of)", "Возраст выражается глаголом to be.", "to_be") { "${it.groupValues[1]} is ${it.groupValues[2]} years old" },
            Rule("\\b(didn't|did not|doesn't|does not|don't|do not) ($pastAlt)\\b", "После do / does / did глагол стоит в начальной форме.", "past_simple") { "${it.groupValues[1]} ${pastToBase[it.groupValues[2].lowercase()]}" },
            Rule("\\b(did|does) (I|you|he|she|it|we|they) ($pastAlt)\\b", "В вопросе с did / does глагол стоит в начальной форме.", "past_simple") { "${it.groupValues[1]} ${it.groupValues[2]} ${pastToBase[it.groupValues[3].lowercase()]}" },
            Rule("\\b(he|she|it) (don't|do not)\\b", "С he, she, it отрицание — doesn't.", "present_simple") { "${it.groupValues[1]} doesn't" },
            Rule("\\b(I|we|you|they) (doesn't|does not)\\b", "С I, we, you, they отрицание — don't.", "present_simple") { "${it.groupValues[1]} don't" },
            Rule("\\b(can|must|should|could|will|would|might|may|cannot|can't|won't|mustn't|shouldn't) to (?!date\\b)([a-z]+)\\b", "После модальных глаголов частица to не нужна.", "can") { "${it.groupValues[1]} ${it.groupValues[2]}" },
            Rule("\\b(can|must|should|could|will|would|might|can't|won't|shouldn't) ($pastAlt)\\b", "После модального глагола нужна начальная форма.", "can") { "${it.groupValues[1]} ${pastToBase[it.groupValues[2].lowercase()]}" },
            Rule("\\b(?!needs? (?:help|work|study)\\b)(want|wants|wanted|need|needs|decided|hope|plan|would like) (go|buy|be|see|learn|become|have|make|do|travel|visit|speak|get|help|know|live|work|eat|drink|play|study)\\b", "Между этими глаголами нужна частица to: want to go.", "gerund_infinitive") { "${it.groupValues[1]} to ${it.groupValues[2]}" },
            Rule("\\bwants? that (I|you|he|she|we|they)\\b", "По-английски: want somebody to do something.", "gerund_infinitive") { val o = mapOf("i" to "me", "he" to "him", "she" to "her", "we" to "us", "they" to "them", "you" to "you"); "${it.value.substringBefore(' ')} ${o[it.groupValues[1].lowercase()]} to" },
            Rule("\\b(enjoy|enjoys|enjoyed|finish|finished|avoid|suggest|mind) to ([a-z]+)\\b", "После enjoy, finish, avoid, suggest, mind нужна форма -ing.", "gerund_infinitive") { "${it.groupValues[1]} ${ingForm(it.groupValues[2])}" },
            Rule("\\blook(ing)? forward to (see|hear|meet|visit|work|get)\\b", "После look forward to нужна форма -ing.", "gerund_infinitive") { "look${it.groupValues[1]} forward to ${ingForm(it.groupValues[2])}" },
            Rule("\\bmore (better|worse|bigger|smaller|cheaper|easier|older|younger|faster|slower|higher|taller|happier|warmer|colder|hotter|stronger|longer|shorter)\\b", "Нельзя соединять more и -er.", "comparatives") { it.groupValues[1] },
            Rule("\\bmost (best|worst|biggest|smallest|cheapest|easiest|oldest|youngest|fastest|highest|tallest)\\b", "Нельзя соединять most и -est.", "comparatives") { it.groupValues[1] },
            Rule("\\b(gooder|more good)\\b", "Good — исключение: better.", "comparatives") { "better" },
            Rule("\\b(badder|more bad)\\b", "Bad — исключение: worse.", "comparatives") { "worse" },
            Rule("\\b(better|worse|bigger|smaller|cheaper|easier|older|younger|faster|taller|colder|warmer) then\\b", "Сравнение вводит than; then — «затем».", "comparatives") { "${it.groupValues[1]} than" },
            Rule("\\b(childs|childrens)\\b", "Множественное число от child — children.", "plurals") { "children" },
            Rule("\\bpeoples\\b", "People — уже множественное число.", "plurals") { "people" },
            Rule("\\b(mans)\\b(?!')", "Множественное число от man — men.", "plurals") { "men" },
            Rule("\\b(womans)\\b(?!')", "Множественное число от woman — women.", "plurals") { "women" },
            Rule("\\bpeople (is|was|has)\\b", "People — множественное число.", "plurals") { "people " + mapOf("is" to "are", "was" to "were", "has" to "have")[it.groupValues[1].lowercase()] },
            Rule("\\b($UNCOUNT)\\b", "Это слово неисчисляемое: у него нет множественного числа.", "quantifiers") { it.value.lowercase().let { w -> if (w == "newses") "news" else w.dropLast(1) } },
            Rule("\\b(an? )(information|advice|furniture|homework|luggage|money|news)\\b(?! (desk|item|agency|channel|centre|center|report))", "Неисчисляемые слова не употребляются с a / an.", "quantifiers") { "some ${it.groupValues[2]}" },
            Rule("\\bmuch (people|friends|books|things|cars|children|places|problems|countries|days|times|words)\\b", "С исчисляемыми — many.", "quantifiers") { "many ${it.groupValues[1]}" },
            Rule("\\bmany (money|time|water|work|information|food|advice|homework|sugar|milk)\\b", "С неисчисляемыми — much или a lot of.", "quantifiers") { "a lot of ${it.groupValues[1]}" },
            Rule("\\b(every) (days|weeks|years|months|mornings|evenings|peoples)\\b", "После every — единственное число.", "quantifiers") { "${it.groupValues[1]} ${it.groupValues[2].dropLast(1)}" },
            Rule("\\bthis (books|people|shoes|things|days|children|words|cars|photos|places)\\b", "Множественное число от this — these.", "this_that") { "these ${it.groupValues[1]}" },
            Rule("\\bin (monday|tuesday|wednesday|thursday|friday|saturday|sunday)\\b", "С днями недели — предлог on.", "prepositions_basic") { "on ${it.groupValues[1].replaceFirstChar { c -> c.uppercase() }}" },
            Rule("\\b(on|at) the (morning|evening|afternoon)\\b", "Правильно: in the ${"morning"}.", "prepositions_basic") { "in the ${it.groupValues[2]}" },
            Rule("\\bin (\\d{1,2}) o'clock\\b", "Точное время — с предлогом at.", "prepositions_basic") { "at ${it.groupValues[1]} o'clock" },
            Rule("\\bin (the )?weekends?\\b", "Правильно: at the weekend.", "prepositions_basic") { "at the weekend" },
            Rule("\\b(go|goes|went|going|come|came) to home\\b", "С home предлог to не нужен.", "prepositions_basic") { "${it.groupValues[1]} home" },
            Rule("\\b(listen|listens|listened|listening) (music|the music|radio|the radio|me|him|her|you|songs|podcasts)\\b", "Listen требует предлога to.", "prepositions_basic") { "${it.groupValues[1]} to ${it.groupValues[2]}" },
            Rule("\\b(depend|depends|depended|depending) (from|of)\\b", "Правильно: depend on.", "prepositions_basic") { "${it.groupValues[1]} on" },
            Rule("\\b(wait|waits|waited|waiting) (me|you|him|her|us|them|a bus|the bus)\\b", "Правильно: wait for somebody.", "prepositions_basic") { "${it.groupValues[1]} for ${it.groupValues[2]}" },
            Rule("\\b(explain|explained) (me|us|him|her|them)\\b", "Правильно: explain something to somebody.", "prepositions_basic") { "${it.groupValues[1]} to ${it.groupValues[2]}" },
            Rule("\\b(said) (me|us|him|her|them)\\b", "Кому-то — tell: told me. Без адресата — said.", "reported_speech") { "told ${it.groupValues[2]}" },
            Rule("\\b(interested) (about|of|on|for)\\b", "Правильно: interested in.", "prepositions_basic") { "interested in" },
            Rule("\\bgood in (english|maths|math|sport|sports|cooking|singing|football)\\b", "Правильно: good at.", "gerund_infinitive") { "good at ${it.groupValues[1]}" },
            Rule("\\bdiscuss about\\b", "Discuss употребляется без предлога.", "prepositions_basic") { "discuss" },
            Rule("\\bif (I|you|he|she|it|we|they) will ([a-z]+)\\b(?! so kind)", "После if о будущем — Present Simple, без will.", "conditionals_01") { m ->
                val who = m.groupValues[1].lowercase(); val v = m.groupValues[2].lowercase(); val third = who in listOf("he", "she", "it")
                if (v == "not") null else "if ${m.groupValues[1]} " + when { v == "be" -> if (third) "is" else if (who == "i") "am" else "are"; third -> thirdForm(v); else -> v }
            },
            Rule("\\bif (I|you|he|she|it|we|they) would (have|be|know|go)\\b(?! been)", "После if не ставим would: If I had / were / knew.", "conditional_2") { "if ${it.groupValues[1]} ${mapOf("have" to "had", "be" to "were", "know" to "knew", "go" to "went")[it.groupValues[2].lowercase()]}" },
            Rule("\\b(I|we|they|he|she) (live|lives|work|works|study|studies|learn|learns|know|knows) ([a-z ]{0,20}?)(since|for) (\\d{4}|(two|three|four|five|six|ten|many|\\d+) (years|months|weeks))\\b", "Действие длится до сих пор — нужен Present Perfect: have lived for / since…", "perfect_vs_past") { m ->
                val v = m.groupValues[2].lowercase(); val b = when (v) { "studies" -> "study"; else -> if (v in listOf("live", "work", "study", "learn", "know")) v else v.dropLast(1) }
                val p = mapOf("live" to "lived", "work" to "worked", "study" to "studied", "learn" to "learned", "know" to "known")[b]
                val aux = if (m.groupValues[1].lowercase() in listOf("he", "she")) "has" else "have"
                "${m.groupValues[1]} $aux $p ${m.groupValues[3]}${m.groupValues[4]} ${m.groupValues[5]}"
            },
            Rule("\\bhave (went|saw|ate|took|wrote|spoke|gave|did|came|drank|broke|knew|forgot)\\b", "После have нужна третья форма глагола.", "present_perfect_intro") { "have " + mapOf("went" to "gone", "saw" to "seen", "ate" to "eaten", "took" to "taken", "wrote" to "written", "spoke" to "spoken", "gave" to "given", "did" to "done", "came" to "come", "drank" to "drunk", "broke" to "broken", "knew" to "known", "forgot" to "forgotten")[it.groupValues[1].lowercase()] },
            Rule("\\b(I|he|she|we|they) (have|has) (seen|been|gone|bought|met|done|visited|eaten|lost|finished|watched|made|arrived)( [a-z']+){0,4} (yesterday|last (week|year|month|night|summer|winter)|(two|three|four|five|\\d+) (days|years|weeks|months) ago)\\b", "С yesterday, last…, ago употребляется Past Simple, а не Present Perfect.", "perfect_vs_past") { m ->
                val p = mapOf("seen" to "saw", "been" to (if (m.groupValues[1].lowercase() in listOf("we", "they")) "were" else "was"), "gone" to "went", "done" to "did", "eaten" to "ate")
                val v = m.groupValues[3].lowercase(); m.value.replaceFirst(Regex("(have|has) $v", RegexOption.IGNORE_CASE), p[v] ?: v)
            },
            Rule("\\b(don't|doesn't|didn't|can't|never) ([a-z]+ )?(nothing|nobody|nowhere)\\b", "В английском только одно отрицание: anything, anybody.", "quantifiers") { "${it.groupValues[1]} ${it.groupValues[2]}" + mapOf("nothing" to "anything", "nobody" to "anybody", "nowhere" to "anywhere")[it.groupValues[3].lowercase()] },
            Rule("\\balthough ([^.!?,]+), but\\b", "Although и but вместе не употребляются.", "conjunctions") { it.value.dropLast(4).trimEnd() },
            Rule("\\bdespite of\\b", "Правильно: despite или in spite of.", "linking") { "despite" },
            Rule("\\b(you're|your) (welcome)\\b", "You're welcome = you are welcome.", "possessives", "spelling") { if (it.groupValues[1].equals("your", true)) "you're welcome" else null },
            Rule("\\bi'm boring\\b", "Boring — скучный. «Мне скучно» — I'm bored.", null) { "I'm bored" },
            Rule("\\bhow (do|does) (it|this|that) (call|calls|called)\\b", "Правильно: What is it called?", "passive") { "what is ${it.groupValues[2]} called" },
            Rule("\\bat me (is|have|has)\\b", "«У меня есть» — I have.", "have_got") { "I have" },
            Rule("\\bin (my|his|her) opinion,? (I|he|she) think(s)?( that)?\\b", "In my opinion и I think означают одно и то же, оставьте что-то одно.", null) { "in ${it.groupValues[1]} opinion," },
            Rule("\\b(the|a|is|to|and|of|in|my|very|I) \\1\\b(?! very)", "Слово повторяется дважды.", null, "spelling") { if (it.groupValues[1].lowercase() == "very") null else it.groupValues[1] },
            Rule("\\bvery like\\b", "«Очень нравится» — like … very much.", null) { "really like" },
            Rule("\\b(yesterday|last (?:week|year|month|night)) (I|we|he|she|they) (go|see|buy|eat|take|come|get|make|meet|have|visit|watch|play|work|do)\\b", "О вчерашнем — Past Simple.", "past_simple") { m ->
                val b = m.groupValues[3].lowercase(); val past = pastToBase.entries.first { it.value == b && !it.key.endsWith("s") }.key
                "${m.groupValues[1]} ${m.groupValues[2]} $past"
            },
        )

    private fun thirdForm(v: String) = when {
            v == "have" -> "has"; v == "do" -> "does"; v == "go" -> "goes"
            v.endsWith("y") && v[v.length - 2] !in "aeiou" -> v.dropLast(1) + "ies"
            v.endsWith("s") || v.endsWith("x") || v.endsWith("ch") || v.endsWith("sh") || v.endsWith("z") -> v + "es"
            else -> v + "s"
        }

        private fun ingForm(v: String): String = ing.entries.firstOrNull { it.value == v.lowercase() }?.key ?: when {
            v in listOf("run", "swim", "get", "sit", "stop", "shop", "put", "cut") -> v + v.last() + "ing"
            v.endsWith("e") && !v.endsWith("ee") && v != "be" -> v.dropLast(1) + "ing"
            else -> v + "ing"
        }
    }
}
