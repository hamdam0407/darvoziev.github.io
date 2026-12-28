package com.englishmaster.app.speech

import android.content.Context
import android.media.*
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import com.englishmaster.app.ai.*
import com.englishmaster.app.data.SettingsStore
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*
import java.io.File
import java.security.MessageDigest
import java.util.Locale
import kotlin.coroutines.resume

/**
 * Озвучивание. Порядок источников:
 * 1) записи Piper, вложенные в приложение; 2) системный синтезатор телефона; 3) Piper на домашнем сервере.
 */
class Speaker(private val ctx: Context, private val ai: AiClient, private val settings: SettingsStore, private val scope: CoroutineScope) {
    private val _playing = MutableStateFlow<String?>(null)
    /** Ключ того, что сейчас звучит. */
    val playing: StateFlow<String?> = _playing
    private val _error = MutableStateFlow<String?>(null)
    val error: StateFlow<String?> = _error
    private var job: Job? = null
    private var tts: TextToSpeech? = null
    private var ttsReady: CompletableDeferred<Boolean>? = null
    private val bundled: Set<String> by lazy { ctx.assets.list("audio").orEmpty().toHashSet() }

    fun clearError() { _error.value = null }
    fun stop() { job?.cancel(); job = null; _playing.value = null }

    fun say(text: String, rate: Float = 1f, key: String = text) = play(listOf(text), rate, key)

    fun play(lines: List<String>, rate: Float = 1f, key: String, voices: List<String> = emptyList(), onLine: (Int) -> Unit = {}, onDone: () -> Unit = {}) {
        val old = job
        job = scope.launch(Dispatchers.Main) {
            old?.cancelAndJoin()
            _playing.value = key; _error.value = null
            try {
                val r = rate * settings.flow.first().speechRate
                lines.forEachIndexed { i, t -> onLine(i); one(t, r, voices.getOrNull(i)); if (i < lines.lastIndex) delay(250) }
                onDone()
            } catch (e: CancellationException) { throw e } catch (e: Exception) { _error.value = e.message } finally { if (_playing.value == key) _playing.value = null }
        }
    }

    fun playFile(f: File, key: String) {
        val old = job
        job = scope.launch(Dispatchers.Main) { old?.cancelAndJoin(); _playing.value = key; try { media(1f) { it.setDataSource(f.path) } } finally { if (_playing.value == key) _playing.value = null } }
    }

    private suspend fun one(text: String, rate: Float, voice: String?) {
        val name = fileName(text, voice)
        when {
            name in bundled -> media(rate) { mp -> ctx.assets.openFd("audio/$name").use { mp.setDataSource(it.fileDescriptor, it.startOffset, it.length) } }
            systemTts() -> system(text, rate, voice)
            (ai.status.value as? AiStatus.Online)?.info?.tts == true -> {
                val f = File(ctx.cacheDir, "tts.wav"); f.writeBytes(ai.synthesize(settings.flow.first(), text, rate)); media(1f) { it.setDataSource(f.path) }
            }
            else -> throw AiException("На телефоне нет английского голоса. Установите его: Настройки → Специальные возможности → Синтез речи.")
        }
    }

    private suspend fun media(rate: Float, src: (MediaPlayer) -> Unit) {
        val mp = MediaPlayer()
        try {
            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
            withContext(Dispatchers.IO) { src(mp); mp.prepare() }
            suspendCancellableCoroutine { c ->
                mp.setOnCompletionListener { if (c.isActive) c.resume(Unit) }
                mp.setOnErrorListener { _, _, _ -> if (c.isActive) c.resume(Unit); true }
                if (rate != 1f) runCatching { mp.playbackParams = PlaybackParams().setSpeed(rate).setPitch(1f) }
                mp.start()
            }
        } finally { mp.release() }
    }

    private suspend fun systemTts(): Boolean {
        ttsReady?.let { return it.await() }
        val d = CompletableDeferred<Boolean>(); ttsReady = d
        tts = TextToSpeech(ctx) { st ->
            val ok = st == TextToSpeech.SUCCESS && listOf(Locale.US, Locale.UK, Locale.ENGLISH).any { l -> tts!!.setLanguage(l) >= TextToSpeech.LANG_AVAILABLE }
            d.complete(ok)
        }
        return withTimeoutOrNull(5000) { d.await() } ?: false.also { ttsReady = null }
    }

    private suspend fun system(text: String, rate: Float, voice: String?) = suspendCancellableCoroutine { c ->
        val t = tts!!; t.setSpeechRate(rate); t.setPitch(when { voice == null -> 1f; voice.startsWith("M") -> 0.8f; else -> 1.15f })
        t.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) {}
            override fun onDone(id: String?) { if (c.isActive) c.resume(Unit) }
            @Deprecated("Deprecated in Java") override fun onError(id: String?) { if (c.isActive) c.resume(Unit) }
        })
        c.invokeOnCancellation { t.stop() }
        t.speak(text, TextToSpeech.QUEUE_FLUSH, Bundle(), "u${System.nanoTime()}")
    }

    companion object {
        /** Имя файла совпадает с content/build_audio.py: sha1("голос|текст"), первые 16 знаков. */
        fun fileName(text: String, voice: String?): String =
            MessageDigest.getInstance("SHA-1").digest("${voice ?: "F1"}|$text".toByteArray()).joinToString("") { "%02x".format(it) }.take(16) + ".ogg"
    }
}
