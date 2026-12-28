package com.englishmaster.app

import com.englishmaster.app.ai.*
import com.englishmaster.app.data.Settings
import com.englishmaster.core.ChatMessage
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.runBlocking
import org.junit.*
import org.junit.Assert.*
import okhttp3.mockwebserver.*

class AiClientTest {
    private val srv = MockWebServer(); private val routes = HashMap<String, Pair<Int, String>>(); private var token = ""
    private val s get() = Settings(true, serverUrl = "http://127.0.0.1:${srv.port}", token = token)
    @Before fun up() { srv.dispatcher = object : Dispatcher() { override fun dispatch(request: RecordedRequest): MockResponse { val (code, b) = if (token.isNotEmpty() && request.getHeader("Authorization") != "Bearer good") 401 to """{"detail":"no"}""" else routes[request.path] ?: (404 to "{}"); return MockResponse().setResponseCode(code).setBody(b) } }; srv.start() }
    @After fun down() = srv.shutdown()

    @Test fun `streams an answer from the home server`() = runBlocking {
        routes["/health"] = 200 to """{"app":"ai-english-master","ollama":true,"models":["qwen2.5:3b"],"default_model":"qwen2.5:3b","stt":true,"tts":false}"""
        routes["/api/chat"] = 200 to """{"message":{"content":"Hel"}}""" + "\n" + """{"message":{"content":"lo"},"done":true}""" + "\n"
        val c = AiClient(); val st = c.refresh(s) as AiStatus.Online; assertTrue(st.info.stt); assertEquals("Hello", c.chat(s, "sys", listOf(ChatMessage("user", "hi"))).toList().joinToString(""))
    }
    @Test fun `works with plain ollama`() = runBlocking { routes["/api/tags"] = 200 to """{"models":[{"name":"llama3.2:3b"}]}"""; val st = AiClient().refresh(s) as AiStatus.Online; assertEquals("llama3.2:3b", st.info.model); assertFalse(st.info.isHomeServer) }
    @Test fun `explains problems in plain words`() = runBlocking {
        val c = AiClient(); assertEquals(AiStatus.NotConfigured, c.refresh(Settings(true)))
        assertTrue((c.refresh(Settings(true, serverUrl = "http://127.0.0.1:1")) as AiStatus.Offline).reason.contains("сервер запущен"))
        token = "bad"; assertEquals("Неверный пароль сервера", (c.refresh(s) as AiStatus.Offline).reason); token = "good"; routes["/api/tags"] = 200 to """{"models":[]}"""; assertTrue((c.refresh(s) as AiStatus.Offline).reason.contains("ollama pull"))
    }
    @Test fun `url is completed`() { assertEquals("http://192.168.1.5:8000", AiClient.normalizeUrl(" 192.168.1.5/ ")); assertEquals("http://pc:11434", AiClient.normalizeUrl("http://pc:11434")); assertEquals("https://x.example", AiClient.normalizeUrl("https://x.example/")) }
}
