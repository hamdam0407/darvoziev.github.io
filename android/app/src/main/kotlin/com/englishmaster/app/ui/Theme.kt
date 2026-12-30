package com.englishmaster.app.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.*
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.englishmaster.app.data.ThemeMode
import com.englishmaster.core.Skill

private val light = lightColorScheme(
    primary = Color(0xFF4A4FCF), onPrimary = Color.White, primaryContainer = Color(0xFFE2E1FF), onPrimaryContainer = Color(0xFF14155C),
    secondary = Color(0xFF8A5A00), onSecondary = Color.White, secondaryContainer = Color(0xFFFFE6BF), onSecondaryContainer = Color(0xFF2B1A00),
    tertiary = Color(0xFF00705C), onTertiary = Color.White, tertiaryContainer = Color(0xFFBFF0E1), onTertiaryContainer = Color(0xFF00201A),
    error = Color(0xFFB3261E), errorContainer = Color(0xFFFFDAD6), onErrorContainer = Color(0xFF410002),
    background = Color(0xFFFAF9FE), onBackground = Color(0xFF1B1B21), surface = Color(0xFFFAF9FE), onSurface = Color(0xFF1B1B21),
    surfaceVariant = Color(0xFFE5E4EF), onSurfaceVariant = Color(0xFF474652), outline = Color(0xFF777683), outlineVariant = Color(0xFFD0CFDB),
    surfaceContainerLowest = Color.White, surfaceContainerLow = Color(0xFFF4F3FA), surfaceContainer = Color(0xFFEFEEF6), surfaceContainerHigh = Color(0xFFE9E8F1), surfaceContainerHighest = Color(0xFFE3E2EC),
)
private val dark = darkColorScheme(
    primary = Color(0xFFBFC1FF), onPrimary = Color(0xFF1D2089), primaryContainer = Color(0xFF3438A6), onPrimaryContainer = Color(0xFFE2E1FF),
    secondary = Color(0xFFF7BC63), onSecondary = Color(0xFF472A00), secondaryContainer = Color(0xFF5C3B00), onSecondaryContainer = Color(0xFFFFE6BF),
    tertiary = Color(0xFF82D7C1), onTertiary = Color(0xFF00382D), tertiaryContainer = Color(0xFF005143), onTertiaryContainer = Color(0xFFBFF0E1),
    error = Color(0xFFFFB4AB), errorContainer = Color(0xFF7D1D17), onErrorContainer = Color(0xFFFFDAD6),
    background = Color(0xFF12131A), onBackground = Color(0xFFE4E2EB), surface = Color(0xFF12131A), onSurface = Color(0xFFE4E2EB),
    surfaceVariant = Color(0xFF464652), onSurfaceVariant = Color(0xFFC8C6D3), outline = Color(0xFF91909D), outlineVariant = Color(0xFF3B3B47),
    surfaceContainerLowest = Color(0xFF0D0E14), surfaceContainerLow = Color(0xFF1A1B23), surfaceContainer = Color(0xFF1F2028), surfaceContainerHigh = Color(0xFF292A33), surfaceContainerHighest = Color(0xFF34353E),
)

/** Nunito: округлый шрифт с кириллицей. Знаки транскрипции берутся из системного. */
@OptIn(androidx.compose.ui.text.ExperimentalTextApi::class)
private val nunito = FontFamily(listOf(400, 500, 600, 700, 800).map { w -> Font(com.englishmaster.app.R.font.nunito, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(w))) })

private val phonetic = FontFamily(Font(com.englishmaster.app.R.font.ipa))
private val brackets = Regex("\\[[^\\]\\s]{1,40}]")
/** Транскрипция в квадратных скобках — отдельным шрифтом: в Nunito нет части фонетических знаков. */
fun ipa(text: String): androidx.compose.ui.text.AnnotatedString = androidx.compose.ui.text.buildAnnotatedString { append(text); brackets.findAll(text).forEach { addStyle(androidx.compose.ui.text.SpanStyle(fontFamily = phonetic), it.range.first, it.range.last + 1) } }

private val type = Typography().run {
    copy(
        headlineMedium = headlineMedium.copy(fontWeight = FontWeight.Bold, fontSize = 28.sp, lineHeight = 34.sp, letterSpacing = (-0.3).sp),
        headlineSmall = headlineSmall.copy(fontWeight = FontWeight.Bold, fontSize = 22.sp, lineHeight = 28.sp),
        titleLarge = titleLarge.copy(fontWeight = FontWeight.SemiBold, fontSize = 20.sp),
        titleMedium = titleMedium.copy(fontWeight = FontWeight.SemiBold, fontSize = 17.sp, lineHeight = 23.sp, letterSpacing = 0.sp),
        bodyLarge = bodyLarge.copy(fontSize = 17.sp, lineHeight = 26.sp, letterSpacing = 0.sp),
        bodyMedium = bodyMedium.copy(fontSize = 15.sp, lineHeight = 21.sp, letterSpacing = 0.sp),
        bodySmall = bodySmall.copy(fontSize = 13.sp, lineHeight = 18.sp, letterSpacing = 0.sp),
        labelLarge = labelLarge.copy(fontSize = 15.sp, letterSpacing = 0.sp, fontWeight = FontWeight.Bold),
    )
}.run {
    copy(displayLarge.copy(fontFamily = nunito), displayMedium.copy(fontFamily = nunito), displaySmall.copy(fontFamily = nunito), headlineLarge.copy(fontFamily = nunito), headlineMedium.copy(fontFamily = nunito, fontWeight = FontWeight.ExtraBold), headlineSmall.copy(fontFamily = nunito, fontWeight = FontWeight.ExtraBold),
        titleLarge.copy(fontFamily = nunito, fontWeight = FontWeight.Bold), titleMedium.copy(fontFamily = nunito, fontWeight = FontWeight.Bold), titleSmall.copy(fontFamily = nunito), bodyLarge.copy(fontFamily = nunito, fontWeight = FontWeight.Medium), bodyMedium.copy(fontFamily = nunito, fontWeight = FontWeight.Medium), bodySmall.copy(fontFamily = nunito, fontWeight = FontWeight.Medium),
        labelLarge.copy(fontFamily = nunito), labelMedium.copy(fontFamily = nunito), labelSmall.copy(fontFamily = nunito))
}
private val shapes = Shapes(small = RoundedCornerShape(10.dp), medium = RoundedCornerShape(16.dp), large = RoundedCornerShape(24.dp))

val LocalDark = staticCompositionLocalOf { false }

@Composable
fun AppTheme(mode: ThemeMode, content: @Composable () -> Unit) {
    val d = when (mode) { ThemeMode.SYSTEM -> isSystemInDarkTheme(); ThemeMode.LIGHT -> false; ThemeMode.DARK -> true }
    CompositionLocalProvider(LocalDark provides d) { MaterialTheme(if (d) dark else light, shapes, type, content) }
}

val Skill.icon get() = when (this) { Skill.GRAMMAR -> "📐"; Skill.VOCABULARY -> "🗂️"; Skill.READING -> "📖"; Skill.LISTENING -> "🎧"; Skill.WRITING -> "✍️"; Skill.SPEAKING -> "🎙️" }
val okColor @Composable get() = MaterialTheme.colorScheme.tertiary
