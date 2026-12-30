package com.englishmaster.app.speech

import android.content.Context
import android.media.*
import com.englishmaster.app.R

/** Короткие сигналы: верно, ошибка, урок пройден. */
class Sounds(ctx: Context) {
    private val pool = SoundPool.Builder().setMaxStreams(2).setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build()
    private val ok = pool.load(ctx, R.raw.ok, 1); private val bad = pool.load(ctx, R.raw.bad, 1); private val done = pool.load(ctx, R.raw.done, 1)
    private fun play(id: Int) { pool.play(id, .5f, .5f, 1, 0, 1f) }
    fun ok() = play(ok); fun bad() = play(bad); fun done() = play(done)
}
