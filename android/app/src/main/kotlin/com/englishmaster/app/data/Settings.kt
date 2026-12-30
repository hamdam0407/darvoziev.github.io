package com.englishmaster.app.data

import android.content.Context
import androidx.datastore.preferences.core.*
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

enum class ThemeMode(val titleRu: String) { SYSTEM("Как в системе"), LIGHT("Светлая"), DARK("Тёмная") }

data class Settings(
    val loaded: Boolean = false, val name: String = "", val minutes: Int = 45, val theme: ThemeMode = ThemeMode.SYSTEM,
    val serverUrl: String = "", val token: String = "", val model: String = "", val useWhisper: Boolean = false,
    val speechRate: Float = 1f, val welcomeSeen: Boolean = false, val planDay: Long = 0,
    val sounds: Boolean = true, /** Минута дня для напоминания, -1 — выключено. */ val remindAt: Int = -1,
)

private val Context.store by preferencesDataStore("settings")

class SettingsStore(private val ctx: Context) {
    private object K {
        val name = stringPreferencesKey("name"); val minutes = intPreferencesKey("minutes"); val theme = stringPreferencesKey("theme")
        val url = stringPreferencesKey("url"); val token = stringPreferencesKey("token"); val model = stringPreferencesKey("model")
        val whisper = booleanPreferencesKey("whisper"); val rate = floatPreferencesKey("rate"); val welcome = booleanPreferencesKey("welcome"); val planDay = longPreferencesKey("planDay"); val sounds = booleanPreferencesKey("sounds"); val remind = intPreferencesKey("remindAt")
    }

    val flow: Flow<Settings> = ctx.store.data.map { p ->
        Settings(true, p[K.name] ?: "", p[K.minutes] ?: 45, ThemeMode.entries.firstOrNull { it.name == p[K.theme] } ?: ThemeMode.SYSTEM,
            p[K.url] ?: "", p[K.token] ?: "", p[K.model] ?: "", p[K.whisper] ?: false, p[K.rate] ?: 1f, p[K.welcome] ?: false, p[K.planDay] ?: 0, p[K.sounds] ?: true, p[K.remind] ?: -1)
    }

    suspend fun update(f: (Settings) -> Settings) {
        ctx.store.edit { p ->
            val s = f(Settings(true, p[K.name] ?: "", p[K.minutes] ?: 45, ThemeMode.entries.firstOrNull { it.name == p[K.theme] } ?: ThemeMode.SYSTEM,
                p[K.url] ?: "", p[K.token] ?: "", p[K.model] ?: "", p[K.whisper] ?: false, p[K.rate] ?: 1f, p[K.welcome] ?: false, p[K.planDay] ?: 0, p[K.sounds] ?: true, p[K.remind] ?: -1))
            p[K.name] = s.name; p[K.minutes] = s.minutes; p[K.theme] = s.theme.name; p[K.url] = s.serverUrl; p[K.token] = s.token; p[K.model] = s.model
            p[K.whisper] = s.useWhisper; p[K.rate] = s.speechRate; p[K.welcome] = s.welcomeSeen; p[K.planDay] = s.planDay; p[K.sounds] = s.sounds; p[K.remind] = s.remindAt
        }
    }
}
