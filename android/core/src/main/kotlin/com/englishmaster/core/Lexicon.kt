package com.englishmaster.core

/** Список английских слов с уровнем CEFR и частотностью: для проверки орфографии и оценки лексики. */
class Lexicon private constructor(private val map: HashMap<String, Int>) {
    // значение: (уровень + 1) * 100 + частота (zipf * 10)
    val size get() = map.size

    operator fun contains(word: String) = word.lowercase() in map

    fun level(word: String): Level? {
        for (c in lemmas(word.lowercase())) {
            val l = (map[c] ?: continue) / 100 - 1
            if (l >= 0) return Level.entries[l]
        }
        return null
    }

    fun frequency(word: String): Int = (map[word.lowercase()] ?: 0) % 100

    fun isKnown(word: String): Boolean {
        val w = word.lowercase().removeSuffix("'s").removeSuffix("'")
        if (lemmas(w).any { it in map }) return true
        // британское написание: organise = organize
        if ("is" in w && lemmas(w.replace(Regex("is(e|ed|es|er|ers|ing|ation|ations|ational)$"), "iz$1")).any { it in map }) return true
        // сложные слова: heat + wave
        return (4..w.length - 4).any { w.substring(0, it).let { a -> frequency(a) >= 38 } && frequency(w.substring(it)) >= 38 }
    }

    /** Ближайшее известное слово (расстояние 1, для длинных слов до 2) или null. */
    fun suggest(word: String): String? {
        val w = word.lowercase()
        if (w.length < 3) return null
        best(edits(w))?.let { return it }
        if (w.length < 6) return null
        return best(edits(w).asSequence().flatMap { edits(it).asSequence() }.asIterable())
    }

    private fun best(c: Iterable<String>): String? =
        c.filter { it.length > 1 && frequency(it) >= 25 }.maxByOrNull { frequency(it) }

    private fun edits(w: String): Set<String> {
        val out = HashSet<String>()
        for (i in 0..w.length) {
            val a = w.substring(0, i); val b = w.substring(i)
            if (b.isNotEmpty()) out += a + b.substring(1)
            if (b.length > 1) out += a + b[1] + b[0] + b.substring(2)
            for (c in 'a'..'z') {
                if (b.isNotEmpty()) out += a + c + b.substring(1)
                out += a + c + b
            }
        }
        out.remove(w)
        return out
    }

    companion object {
        fun parse(text: String): Lexicon {
            val m = HashMap<String, Int>(100_000)
            text.lineSequence().forEach { line ->
                val p = line.split(' ')
                if (p.size == 3) m[p[0]] = ((p[1].toIntOrNull() ?: -1) + 1) * 100 + p[2].toInt().coerceIn(0, 99)
            }
            return Lexicon(m)
        }

        private val rules = listOf(
            "ies" to "y", "ves" to "f", "ves" to "fe", "es" to "", "s" to "", "ied" to "y", "ed" to "", "ed" to "e",
            "ing" to "", "ing" to "e", "ier" to "y", "iest" to "y", "er" to "", "er" to "e", "est" to "", "est" to "e",
            "ily" to "y", "ly" to "", "ness" to "", "iness" to "y",
        )

        private val irregular: Map<String, String> = (
            "went go,gone go,saw see,seen see,took take,taken take,came come,gave give,given give,got get,made make,said say," +
                "told tell,thought think,bought buy,brought bring,found find,left leave,knew know,known know,wrote write,written write," +
                "ate eat,eaten eat,drank drink,drunk drink,ran run,swam swim,sang sing,sung sing,began begin,begun begin,spoke speak," +
                "spoken speak,broke break,broken break,chose choose,chosen choose,drove drive,driven drive,fell fall,fallen fall," +
                "felt feel,flew fly,flown fly,forgot forget,forgotten forget,grew grow,grown grow,heard hear,held hold,kept keep," +
                "led lead,lent lend,lost lose,met meet,paid pay,rode ride,ridden ride,rang ring,rung ring,rose rise,risen rise,sold sell," +
                "sent send,shook shake,slept sleep,spent spend,stood stand,stole steal,stolen steal,taught teach,threw throw,thrown throw," +
                "understood understand,woke wake,wore wear,worn wear,won win,children child,men man,women woman,feet foot,teeth tooth," +
                "mice mouse,better good,best good,worse bad,worst bad,built build,caught catch,fought fight,hid hide,hidden hide,became become," +
                "is be,are be,am be,was be,were be,been be,has have,had have,does do,did do,done do,wives wife,lives life,knives knife"
            ).split(',').associate { it.substringBefore(' ') to it.substringAfter(' ') }

        /** Возможные начальные формы слова, начиная с самого слова. */
        fun lemmas(w: String): List<String> {
            val out = LinkedHashSet<String>()
            out += w
            irregular[w]?.let { out += it }
            for ((suf, rep) in rules) if (w.endsWith(suf) && w.length > suf.length + 1) {
                val b = w.dropLast(suf.length)
                out += b + rep
                if (rep.isEmpty() && b.length > 2 && b[b.length - 1] == b[b.length - 2]) out += b.dropLast(1)
            }
            return out.toList()
        }
    }
}
