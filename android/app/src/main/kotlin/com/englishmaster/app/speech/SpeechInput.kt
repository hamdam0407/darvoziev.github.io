package com.englishmaster.app.speech

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.media.*
import com.englishmaster.app.BuildConfig
import com.englishmaster.app.ai.*
import com.englishmaster.app.data.SettingsStore
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.*
import kotlinx.serialization.json.*
import org.vosk.Model
import org.vosk.Recognizer
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.sqrt

sealed interface MicState {
    data object Idle : MicState
    data object Preparing : MicState
    data class Listening(val partial: String, val level: Float) : MicState
    data object Processing : MicState
}

/** Запись с микрофона и распознавание. По умолчанию — Vosk на самом телефоне, без интернета; по желанию — Whisper на домашнем сервере. */
class SpeechInput(private val ctx: Context, private val ai: AiClient, private val settings: SettingsStore) {
    private val _state = MutableStateFlow<MicState>(MicState.Idle)
    val state: StateFlow<MicState> = _state
    private var model: Model? = null
    @Volatile private var stopRequested = false
    /** Последняя запись (WAV) — чтобы ученик мог услышать себя. */
    var lastWav: File? = null; private set

    fun hasPermission() = ctx.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
    fun stop() { stopRequested = true }

    @Synchronized private fun loadModel(): Model {
        model?.let { return it }
        val dir = File(ctx.noBackupFilesDir, "vosk-${BuildConfig.VERSION_CODE}"); val ready = File(dir, "ready")
        if (!ready.exists()) { ctx.noBackupFilesDir.listFiles { f -> f.name.startsWith("vosk-") }?.forEach { it.deleteRecursively() } // и копия прошлой версии
            copyAsset("model-en", dir); ready.createNewFile() }
        return Model(dir.path).also { model = it }
    }

    private fun copyAsset(path: String, to: File) {
        val kids = ctx.assets.list(path).orEmpty()
        if (kids.isEmpty()) { to.parentFile?.mkdirs(); ctx.assets.open(path).use { i -> to.outputStream().use { i.copyTo(it) } } }
        else { to.mkdirs(); kids.forEach { copyAsset("$path/$it", File(to, it)) } }
    }

    /** Записывает до вызова [stop] (или [maxSeconds]) и возвращает распознанную речь. */
    @SuppressLint("MissingPermission")
    suspend fun listen(maxSeconds: Int = 120): SpeechResult = withContext(Dispatchers.IO) {
        check(_state.value == MicState.Idle) { "Запись уже идёт" }
        if (!hasPermission()) throw AiException("Нет доступа к микрофону")
        stopRequested = false
        _state.value = MicState.Preparing
        var rec: AudioRecord? = null; var vosk: Recognizer? = null
        try {
            val size = maxOf(AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT), 8000)
            rec = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, size)
            if (rec.state != AudioRecord.STATE_INITIALIZED) throw AiException("Микрофон занят другим приложением")
            rec.startRecording()
            val pcm = ByteArrayOutputStream(); val parts = ArrayList<String>(); val live = MutableStateFlow("")
            coroutineScope {
                // Запись идёт отдельно от распознавания: иначе на медленном телефоне терялись бы куски речи.
                val chunks = Channel<ByteArray>(Channel.UNLIMITED)
                val mic = rec
                launch {
                    try {
                        val buf = ByteArray(3200)
                        while (isActive && !stopRequested && pcm.size() < maxSeconds * RATE * 2) {
                            val n = mic.read(buf, 0, buf.size)
                            if (n <= 0) throw AiException("Не удалось прочитать звук с микрофона")
                            pcm.write(buf, 0, n); chunks.trySend(buf.copyOf(n))
                            _state.value = MicState.Listening(live.value, loudness(buf, n))
                        }
                        mic.stop()
                        _state.value = MicState.Processing
                    } finally { chunks.close() }
                }
                val r = Recognizer(loadModel(), RATE.toFloat()).also { it.setWords(true); vosk = it }
                var n = 0
                for (b in chunks) {
                    if (r.acceptWaveForm(b, b.size)) parts += r.result
                    if (n++ % 5 != 0) continue // субтитры раз в полсекунды: на слабом телефоне каждый кадр дорог
                    val partial = Json.parseToJsonElement(r.partialResult).jsonObject["partial"]?.jsonPrimitive?.content.orEmpty()
                    live.value = (parts.map { textOf(it) } + partial).filter { it.isNotBlank() }.joinToString(" ")
                }
                parts += r.finalResult
            }
            val wav = wav(pcm.toByteArray())
            lastWav = File(ctx.cacheDir, "last.wav").also { it.writeBytes(wav) }
            val local = merge(parts, pcm.size() / 2.0 / RATE)
            val s = settings.flow.first(); val online = (ai.status.value as? AiStatus.Online)?.info
            if (s.useWhisper && online?.stt == true && pcm.size() > RATE) runCatching { ai.transcribe(s, wav) }.onFailure { if (it is CancellationException) throw it }.getOrNull() ?: local else local
        } catch (e: UnsatisfiedLinkError) { throw AiException("Распознавание речи не поддерживается этим процессором")
        } finally {
            rec?.release(); vosk?.close(); _state.value = MicState.Idle
        }
    }

    /** Распознаёт готовый WAV 16 кГц моно (используется при проверке движка). */
    fun recognizeFile(wav: File): SpeechResult = Recognizer(loadModel(), RATE.toFloat()).use { r ->
        r.setWords(true); val b = wav.readBytes().drop(44).toByteArray(); val parts = ArrayList<String>()
        b.toList().chunked(3200).forEach { c -> if (r.acceptWaveForm(c.toByteArray(), c.size)) parts += r.result }
        parts += r.finalResult; merge(parts, b.size / 2.0 / RATE)
    }

    companion object {
        const val RATE = 16000
        private fun textOf(j: String) = Json.parseToJsonElement(j).jsonObject["text"]?.jsonPrimitive?.content.orEmpty()

        fun merge(parts: List<String>, seconds: Double): SpeechResult {
            val words = parts.flatMap { p ->
                Json.parseToJsonElement(p).jsonObject["result"]?.jsonArray.orEmpty().map { it.jsonObject }.map { o ->
                    SpokenWord(o["word"]!!.jsonPrimitive.content, o["start"]!!.jsonPrimitive.double, o["end"]!!.jsonPrimitive.double, o["conf"]!!.jsonPrimitive.double)
                }
            }
            return SpeechResult(parts.map { textOf(it) }.filter { it.isNotBlank() }.joinToString(" "), words, seconds)
        }

        private fun loudness(b: ByteArray, n: Int): Float {
            val s = ByteBuffer.wrap(b, 0, n).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer(); var sum = 0.0; val k = s.remaining()
            while (s.hasRemaining()) { val v = s.get() / 32768.0; sum += v * v }
            return (sqrt(sum / k.coerceAtLeast(1)) * 6).toFloat().coerceIn(0f, 1f)
        }

        fun wav(pcm: ByteArray): ByteArray = ByteBuffer.allocate(44 + pcm.size).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray()); putInt(36 + pcm.size); put("WAVEfmt ".toByteArray()); putInt(16); putShort(1); putShort(1); putInt(RATE); putInt(RATE * 2); putShort(2); putShort(16)
            put("data".toByteArray()); putInt(pcm.size); put(pcm)
        }.array()
    }
}
