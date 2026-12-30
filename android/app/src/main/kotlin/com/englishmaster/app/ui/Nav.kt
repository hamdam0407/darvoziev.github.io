package com.englishmaster.app.ui

import androidx.compose.animation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.*
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.*
import androidx.navigation.compose.*
import com.englishmaster.app.data.Settings
import com.englishmaster.core.*
import kotlinx.coroutines.flow.map

private data class Tab(val route: String, val title: String, val icon: ImageVector)
private val tabs = listOf(Tab("home", "Уроки", Icons.Default.Home), Tab("teacher", "Учитель", Icons.Default.AutoAwesome), Tab("skills", "Навыки", Icons.Default.School), Tab("progress", "Прогресс", Icons.Default.Insights), Tab("settings", "Настройки", Icons.Default.Settings))

fun PlanTask.route() = taskRoute(kind, refId)
fun taskRoute(kind: TaskKind, ref: String): String = when (kind) {
    TaskKind.GRAMMAR_LESSON -> "topic/$ref"; TaskKind.GRAMMAR_TEST -> "quiz/topic/$ref"; TaskKind.VOCAB -> "cards"; TaskKind.READING -> "reading/$ref"; TaskKind.LISTENING -> "listening/$ref"
    TaskKind.SPEAKING_DRILL -> "drill"; TaskKind.SPEAKING_DIALOG -> "dialog/$ref"; TaskKind.WRITING -> "writing/$ref"; TaskKind.MISTAKES -> "quiz/mistakes/all"; TaskKind.CHECKPOINT -> "quiz/checkpoint/week"; TaskKind.DIAGNOSTIC -> "diagnostic"
}

@Composable
fun AppRoot(settings: Settings) {
    val c = LocalContainer.current
    val hasReport by remember { c.repo.reports.map<List<DiagnosticReport>, Boolean?> { it.isNotEmpty() } }.collectAsStateWithLifecycle(null)
    if (!settings.loaded || hasReport == null) { Surface(Modifier.fillMaxSize()) {}; return }
    // первый запуск всегда начинается с диагностики
    val start = remember { if (hasReport == true) "home" else if (settings.welcomeSeen) "diagnostic" else "welcome" }
    LaunchedEffect(settings.serverUrl, settings.token, settings.model) { c.ai.refresh(settings) }

    val nav = rememberNavController(); val entry by nav.currentBackStackEntryAsState(); val route = entry?.destination?.route
    val back: () -> Unit = { nav.popBackStack() }
    val go: (String) -> Unit = { nav.navigate(it) { launchSingleTop = true; if (it == "welcome") popUpTo(nav.graph.id) { inclusive = true } } }
    Scaffold(contentWindowInsets = WindowInsets(0), bottomBar = {
        AnimatedVisibility(tabs.any { it.route == route }, enter = fadeIn(), exit = shrinkVertically()) {
            NavigationBar { tabs.forEach { t -> NavigationBarItem(t.route == route, { nav.navigate(t.route) { popUpTo("home") { saveState = true }; launchSingleTop = true; restoreState = true } }, { Icon(t.icon, null) }, label = { Text(t.title, maxLines = 1) }) } }
        }
    }) { p ->
        NavHost(nav, start, Modifier.padding(p).consumeWindowInsets(p), enterTransition = { fadeIn() + slideInHorizontally { it / 12 } }, exitTransition = { fadeOut() }, popEnterTransition = { fadeIn() }, popExitTransition = { fadeOut() + slideOutHorizontally { it / 12 } }) {
            composable("welcome") { WelcomeScreen { go("diagnostic") } }
            composable("diagnostic?skill={skill}", listOf(navArgument("skill") { nullable = true })) { e ->
                DiagnosticScreen(e.arguments?.getString("skill")?.let { Skill.valueOf(it) }, onExit = if (hasReport == true) back else null) { nav.navigate("report") { popUpTo(nav.graph.id) { inclusive = true } } }
            }
            composable("report") { ReportScreen(go) { nav.navigate("home") { popUpTo(nav.graph.id) { inclusive = true } } } }
            composable("home") { PathScreen(go) }
            composable("today") { HomeScreen(settings, back, go) }
            composable("lesson/{id}") { LessonScreen(it.arg("id"), settings, back) }
            composable("plan") { PlanScreen(back, go) }
            composable("teacher") { TeacherScreen(go) }
            composable("skills") { SkillsScreen(go) }
            composable("progress") { ProgressScreen(go) }
            composable("settings") { SettingsScreen(settings, go) }
            composable("about") { AboutScreen(back) }
            composable("grammar") { GrammarScreen(back, go) }
            composable("topic/{id}") { TopicScreen(it.arg("id"), back) { r -> nav.navigate(r) { popUpTo("topic/{id}") { inclusive = true } } } }
            composable("quiz/{kind}/{ref}") { QuizScreen(it.arg("kind"), it.arg("ref"), back, go) }
            composable("vocabulary") { VocabularyScreen(back, go) }
            composable("cards") { CardsScreen(back) }
            composable("dictionary") { DictionaryScreen(back) }
            composable("reading") { ReadingListScreen(back, go) }
            composable("reading/{id}") { ReadingScreen(it.arg("id"), back) }
            composable("listening") { ListeningListScreen(back, go) }
            composable("listening/{id}") { ListeningScreen(it.arg("id"), back) }
            composable("speaking") { SpeakingScreen(back, go) }
            composable("drill") { DrillScreen(back) }
            composable("topics") { OpenTalkScreen(back) }
            composable("dialog/{id}") { DialogScreen(it.arg("id"), back) }
            composable("writing") { WritingListScreen(back, go) }
            composable("writing/{id}") { WritingScreen(it.arg("id"), back) }
        }
    }
}

private fun NavBackStackEntry.arg(n: String) = arguments!!.getString(n)!!
