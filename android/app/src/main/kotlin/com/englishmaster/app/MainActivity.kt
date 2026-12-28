package com.englishmaster.app

import android.os.Bundle
import android.os.SystemClock
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.*
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.englishmaster.app.data.Settings
import com.englishmaster.app.ui.*
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    private var resumedAt = 0L
    private val c get() = (application as App).container

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val s by c.settings.flow.collectAsStateWithLifecycle(Settings())
            AppTheme(s.theme) {
                val dark = LocalDark.current
                LaunchedEffect(dark) { val t = Color.Transparent.toArgb(); val st = if (dark) SystemBarStyle.dark(t) else SystemBarStyle.light(t, t); enableEdgeToEdge(st, st) }
                CompositionLocalProvider(LocalContainer provides c) { AppRoot(s) }
            }
        }
    }

    override fun onResume() {
        super.onResume(); resumedAt = SystemClock.elapsedRealtime()
        c.scope.launch { c.repo.dailyReplan() }
    }

    override fun onPause() {
        super.onPause(); val sec = ((SystemClock.elapsedRealtime() - resumedAt) / 1000).toInt()
        c.speaker.stop(); c.mic.stop()
        c.scope.launch { c.repo.addTime(sec) }
    }
}
