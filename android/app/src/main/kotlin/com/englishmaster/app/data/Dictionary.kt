package com.englishmaster.app.data

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import com.englishmaster.app.BuildConfig
import com.englishmaster.core.Lexicon
import java.io.File

data class DictEntry(val word: String, val ipa: String, val ru: String)

/** Офлайн-словарь (Мюллер + слова курса), готовая база SQLite из assets. */
class Dictionary(private val ctx: Context) {
    private val db: SQLiteDatabase by lazy {
        val f = File(ctx.noBackupFilesDir, "dictionary-${BuildConfig.VERSION_CODE}.db")
        if (!f.exists()) {
            ctx.noBackupFilesDir.listFiles { x -> x.name.startsWith("dictionary-") }?.forEach { it.delete() } // копия прошлой версии
            val tmp = File(f.path + ".tmp")
            ctx.assets.open("dictionary.db").use { i -> tmp.outputStream().use { i.copyTo(it) } }
            tmp.renameTo(f)
        }
        SQLiteDatabase.openDatabase(f.path, null, SQLiteDatabase.OPEN_READONLY or SQLiteDatabase.NO_LOCALIZED_COLLATORS)
    }

    private fun exact(w: String): DictEntry? = db.rawQuery("SELECT word, ipa, ru FROM entry WHERE word = ?", arrayOf(w)).use {
        if (it.moveToFirst()) DictEntry(it.getString(0), it.getString(1), it.getString(2)) else null
    }

    /** Ищет слово, а если его нет — начальную форму (went → go, cities → city). */
    @Synchronized fun find(raw: String): DictEntry? {
        val w = raw.trim().replace('’', '\'').removeSuffix("'s").trim('\'')
        if (w.isEmpty()) return null
        var fallback: DictEntry? = null
        for (c in Lexicon.lemmas(w.lowercase())) {
            val e = exact(c) ?: continue
            if (!e.ru.startsWith("форма слова")) return e
            if (fallback == null) fallback = e
        }
        return fallback
    }

    @Synchronized fun search(prefix: String, limit: Int = 40): List<DictEntry> {
        val p = prefix.trim().replace("%", "").replace("_", "")
        if (p.isEmpty()) return emptyList()
        val ru = p.any { it in 'а'..'я' || it in 'А'..'Я' }
        val sql = if (ru) "SELECT word, ipa, ru FROM entry WHERE ru LIKE ? OR ru LIKE ? ORDER BY level < 0, level, length(word) LIMIT $limit"
            else "SELECT word, ipa, ru FROM entry WHERE word LIKE ? ORDER BY length(word), word LIMIT $limit"
        val args = if (ru) p.lowercase().let { arrayOf("$it%", "%\n$it%") } else arrayOf("$p%")
        return db.rawQuery(sql, args).use { c -> buildList { while (c.moveToNext()) add(DictEntry(c.getString(0), c.getString(1), c.getString(2))) } }
    }
}
