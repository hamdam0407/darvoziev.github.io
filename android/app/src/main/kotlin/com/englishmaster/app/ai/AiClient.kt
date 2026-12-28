package com.englishmaster.app.ai

import com.englishmaster.app.data.Settings
import com.englishmaster.core.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*
import kotlinx.serialization.json.*
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

data class ServerInfo(val models: List<String>, val model: String, val stt: Boolean, val tts: Boolean, val isHomeServer: Boolean)
class AiException(message: String) : IOException(message)

sealed interface AiStatus {
    data object NotConfigured : AiStatus
    data object Checking : AiStatus
    data class Online(val info: ServerInfo) : AiStatus
    data class Offline(val reason: String) : AiStatus
}

/** Клиент сервера проекта и самой Ollama: у них одинаковый протокол чата. */
class AiClient {
    private val json = Json { ignoreUnknownKeys = true }
    private val _status = MutableStateFlow<AiStatus>(AiStatus.NotConfigured)
    val status: StateFlow<AiStatus> = _status

    companion object {
        /** «192.168.1.5» → «http://192.168.1.5:8000». */
        fun normalizeUrl(raw: String): String {
            var u = raw.trim().trimEnd('/')
            if (u.isEmpty()) return ""
            if (!u.startsWith("http://") && !u.startsWith("https://")) u = "http://$u"
            if (!Regex("^https?://[^/]+:\\d+").containsMatchIn(u) && u.startsWith("http://")) u += ":8000"
            return u
        }
    }

    private fun open(s: Settings, path: String, timeout: Int): HttpURLConnection = (URL(s.serverUrl + path).openConnection() as HttpURLConnection).apply {
        connectTimeout = 5000; readTimeout = timeout
        if (s.token.isNotEmpty()) setRequestProperty("Authorization", "Bearer ${s.token}")
    }

    private fun HttpURLConnection.check() {
        if (responseCode in 200..299) return
        val body = errorStream?.bufferedReader()?.use { it.readText() }.orEmpty()
        val msg = runCatching { json.parseToJsonElement(body).jsonObject.let { it["detail"] ?: it["error"] }?.jsonPrimitive?.content }.getOrNull()
        throw AiException(if (responseCode == 401) "Неверный пароль сервера" else msg ?: "Сервер ответил ошибкой $responseCode")
    }

    suspend fun refresh(s: Settings): AiStatus {
        if (s.serverUrl.isBlank()) return AiStatus.NotConfigured.also { _status.value = it }
        _status.value = AiStatus.Checking
        val st = withContext(Dispatchers.IO) {
            try { probe(s) } catch (e: Exception) { if (e is CancellationException) throw e; AiStatus.Offline(explain(e)) }
        }
        _status.value = st
        return st
    }

    private fun probe(s: Settings): AiStatus {
        val home = runCatching { open(s, "/health", 8000).run { try { check(); json.parseToJsonElement(inputStream.bufferedReader().readText()).jsonObject } finally { disconnect() } } }
        (home.exceptionOrNull() as? AiException)?.let { if ("пароль" in it.message.orEmpty()) throw it }
        home.exceptionOrNull()?.let { if (it !is AiException && it !is IllegalArgumentException) throw it }
        val h = home.getOrNull()
        if (h != null && h["app"]?.jsonPrimitive?.contentOrNull == "ai-english-master") {
            val models = h["models"]!!.jsonArray.map { it.jsonPrimitive.content }
            val stt = h["stt"]?.jsonPrimitive?.booleanOrNull == true; val tts = h["tts"]?.jsonPrimitive?.booleanOrNull == true
            if (models.isEmpty() && !stt && !tts) return AiStatus.Offline("Сервер работает, но в Ollama нет моделей. Выполните на компьютере: ollama pull qwen2.5:3b")
            return AiStatus.Online(ServerInfo(models, s.model.takeIf { it in models } ?: h["default_model"]!!.jsonPrimitive.content, stt, tts, true))
        }
        val c = open(s, "/api/tags", 8000)
        val models = try { c.check(); json.parseToJsonElement(c.inputStream.bufferedReader().readText()).jsonObject["models"]!!.jsonArray.map { it.jsonObject["name"]!!.jsonPrimitive.content } } finally { c.disconnect() }
        if (models.isEmpty()) return AiStatus.Offline("Ollama работает, но моделей нет. Выполните: ollama pull qwen2.5:3b")
        return AiStatus.Online(ServerInfo(models, s.model.takeIf { it in models } ?: models.first(), stt = false, tts = false, isHomeServer = false))
    }

    private fun explain(e: Exception): String = when (e) {
        is AiException -> e.message!!
        is java.net.UnknownHostException, is java.net.MalformedURLException -> "Адрес сервера не найден. Проверьте, что он введён верно."
        is java.net.SocketTimeoutException -> "Сервер не ответил вовремя. Проверьте, что телефон и компьютер в одной сети Wi-Fi."
        is java.net.ConnectException -> "Нет соединения. Проверьте, что сервер запущен, а брандмауэр его не блокирует."
        else -> "Нет связи с сервером: ${e.message ?: e.javaClass.simpleName}"
    }

    /** Ответ модели по частям. Ошибки — в виде [AiException] с понятным текстом. */
    fun chat(s: Settings, system: String, history: List<ChatMessage>, asJson: Boolean = false): Flow<String> = flow {
        val info = (status.value as? AiStatus.Online)?.info ?: (refresh(s) as? AiStatus.Online)?.info ?: throw AiException((status.value as? AiStatus.Offline)?.reason ?: "ИИ-модель не подключена")
        if (info.model.isEmpty()) throw AiException("На сервере нет языковой модели. Выполните: ollama pull qwen2.5:3b")
        val body = buildJsonObject {
            put("model", info.model); put("stream", true)
            if (asJson) put("format", "json")
            putJsonObject("options") { put("temperature", if (asJson) 0.1 else 0.6); put("num_ctx", 4096) }
            putJsonArray("messages") {
                addJsonObject { put("role", "system"); put("content", system) }
                history.forEach { addJsonObject { put("role", it.role); put("content", it.text) } }
            }
        }.toString().toByteArray()
        val c = open(s, "/api/chat", 180_000)
        try {
            c.requestMethod = "POST"; c.doOutput = true; c.setRequestProperty("Content-Type", "application/json")
            c.outputStream.use { it.write(body) }
            c.check()
            c.inputStream.bufferedReader().use { r ->
                while (true) {
                    currentCoroutineContext().ensureActive()
                    val line = r.readLine() ?: break
                    if (line.isBlank()) continue
                    val o = json.parseToJsonElement(line).jsonObject
                    o["error"]?.let { throw AiException(it.jsonPrimitive.content) }
                    o["message"]?.jsonObject?.get("content")?.jsonPrimitive?.contentOrNull?.let { if (it.isNotEmpty()) emit(it) }
                }
            }
        } catch (e: CancellationException) { throw e
        } catch (e: Exception) { throw AiException(explain(e)) } finally { c.disconnect() }
    }.flowOn(Dispatchers.IO)

    suspend fun transcribe(s: Settings, wav: ByteArray): SpeechResult = withContext(Dispatchers.IO) {
        val b = "----aem${System.nanoTime()}"
        val c = open(s, "/stt", 120_000)
        try {
            c.requestMethod = "POST"; c.doOutput = true; c.setRequestProperty("Content-Type", "multipart/form-data; boundary=$b")
            c.outputStream.use { o ->
                o.write("--$b\r\nContent-Disposition: form-data; name=\"file\"; filename=\"speech.wav\"\r\nContent-Type: audio/wav\r\n\r\n".toByteArray()); o.write(wav); o.write("\r\n--$b--\r\n".toByteArray())
            }
            c.check(); json.decodeFromString<SpeechResult>(c.inputStream.bufferedReader().readText())
        } finally { c.disconnect() }
    }

    suspend fun synthesize(s: Settings, text: String, speed: Float): ByteArray = withContext(Dispatchers.IO) {
        val c = open(s, "/tts", 60_000)
        try {
            c.requestMethod = "POST"; c.doOutput = true; c.setRequestProperty("Content-Type", "application/json")
            c.outputStream.use { it.write(buildJsonObject { put("text", text.take(2000)); put("speed", speed.coerceIn(.5f, 2f)) }.toString().toByteArray()) }
            c.check(); c.inputStream.readBytes()
        } finally { c.disconnect() }
    }
}
