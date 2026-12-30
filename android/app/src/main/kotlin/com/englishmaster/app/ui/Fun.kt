package com.englishmaster.app.ui

import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.*
import kotlin.math.*
import kotlin.random.Random

/** Цвета разделов дорожки: белый текст на них читается и в светлой, и в тёмной теме. */
val unitColors = listOf(Color(0xFF5B5FE8), Color(0xFF0B8571), Color(0xFFC2570A), Color(0xFFC93A74), Color(0xFF1A73C7), Color(0xFF8646CF))
fun Color.darker(k: Float = .74f) = Color(red * k, green * k, blue * k, alpha)

/** Объёмная кнопка: при нажатии «проседает» на толщину нижней грани. */
@Composable
fun Chunky(onClick: () -> Unit, modifier: Modifier = Modifier, color: Color = MaterialTheme.colorScheme.primary, content: Color = MaterialTheme.colorScheme.onPrimary, edge: Color = color.darker(), enabled: Boolean = true, shape: Shape = RoundedCornerShape(16.dp), depth: Dp = 4.dp, label: String? = null, body: @Composable BoxScope.() -> Unit) {
    val src = remember { MutableInteractionSource() }; val down by src.collectIsPressedAsState(); val y by animateDpAsState(if (down && enabled) depth else 0.dp, tween(60), label = "press")
    val c = if (enabled) color else MaterialTheme.colorScheme.surfaceContainerHighest; val e = if (enabled) edge else c; val t = if (enabled) content else MaterialTheme.colorScheme.onSurfaceVariant
    Box(modifier.clickable(src, null, enabled, role = androidx.compose.ui.semantics.Role.Button, onClick = onClick).then(if (label != null) Modifier.semantics { contentDescription = label } else Modifier)) {
        Box(Modifier.matchParentSize().padding(top = depth).background(e, shape))
        CompositionLocalProvider(LocalContentColor provides t) { Box(Modifier.padding(bottom = depth).offset { IntOffset(0, y.roundToPx()) }.fillMaxWidth().background(c, shape), Alignment.Center, content = body) }
    }
}

@Composable
fun BigButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, color: Color = MaterialTheme.colorScheme.primary, content: Color = MaterialTheme.colorScheme.onPrimary, enabled: Boolean = true) =
    Chunky(onClick, modifier.fillMaxWidth(), color, content, enabled = enabled) { Text(text, Modifier.padding(16.dp, 14.dp), style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center) }

enum class Mood { HAPPY, CHEER, SAD }

/** Лис Арчи — персонаж приложения. Нарисован кодом, поэтому чёткий на любом экране. */
@Composable
fun Fox(mood: Mood, modifier: Modifier = Modifier.size(96.dp)) {
    val t = rememberInfiniteTransition(label = "fox")
    val bob by t.animateFloat(0f, 1f, infiniteRepeatable(tween(if (mood == Mood.CHEER) 420 else 1500, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "bob")
    val blink by t.animateFloat(0f, 1f, infiniteRepeatable(tween(3600, easing = LinearEasing)), label = "blink")
    val orange = Color(0xFFF07B2B); val deep = Color(0xFFCB5A12); val cream = Color(0xFFFFF3E3); val ink = Color(0xFF2B2233); val scarf = Color(0xFF5B5FE8)
    Canvas(modifier.clearAndSetSemantics { }) {
        val s = size.minDimension / 100f
        withTransform({ translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2 - bob * s * (if (mood == Mood.CHEER) 7 else 2)); scale(s, s, Offset.Zero) }) {
            fun shape(c: Color, f: Path.() -> Unit) = drawPath(Path().apply(f), c)
            // шарф и плечи
            shape(orange) { moveTo(26f, 100f); quadraticTo(28f, 78f, 50f, 78f); quadraticTo(72f, 78f, 74f, 100f); close() }
            drawRoundRect(scarf, Offset(28f, 78f), Size(44f, 11f), CornerRadius(5.5f)); drawRoundRect(scarf.darker(.85f), Offset(57f, 84f), Size(10f, 16f), CornerRadius(4f))
            // уши: у грустного опущены
            val d = if (mood == Mood.SAD) 9f else 0f
            for (m in listOf(1f, -1f)) { fun x(v: Float) = if (m > 0) v else 100 - v
                shape(orange) { moveTo(x(14f), 42f); lineTo(x(15f - d), 7f + d * 1.6f); quadraticTo(x(18f - d), 4f + d * 1.6f, x(22f - d / 2), 7f + d); lineTo(x(46f), 26f); close() }
                shape(ink) { moveTo(x(20f), 28f); lineTo(x(20f - d), 14f + d * 1.5f); lineTo(x(34f), 25f); close() } }
            // голова
            shape(orange) { moveTo(50f, 20f); cubicTo(76f, 20f, 90f, 36f, 92f, 53f); cubicTo(88f, 60f, 70f, 74f, 57f, 82f); quadraticTo(50f, 86f, 43f, 82f); cubicTo(30f, 74f, 12f, 60f, 8f, 53f); cubicTo(10f, 36f, 24f, 20f, 50f, 20f); close() }
            for (m in listOf(1f, -1f)) { fun x(v: Float) = if (m > 0) v else 100 - v
                shape(cream) { moveTo(x(8f), 53f); cubicTo(x(22f), 48f, x(40f), 54f, x(50f), 70f); lineTo(x(50f), 84f); quadraticTo(x(46f), 84f, x(43f), 82f); cubicTo(x(30f), 74f, x(12f), 60f, x(8f), 53f); close() } }
            shape(deep.copy(alpha = .35f)) { moveTo(44f, 20.4f); lineTo(50f, 36f); lineTo(56f, 20.4f); close() }
            // глаза
            val shut = mood == Mood.CHEER || blink > .96f; val pen = Stroke(3.4f, cap = StrokeCap.Round)
            for (cx in listOf(33f, 67f)) if (shut) drawArc(ink, 200f, 140f, false, Offset(cx - 6, 45f), Size(12f, 11f), style = pen)
            else { drawOval(ink, Offset(cx - 4.6f, 42f), Size(9.2f, 11.5f)); drawCircle(Color.White, 1.8f, Offset(cx + 1.6f, 45.4f)) }
            if (mood == Mood.SAD) { drawLine(ink, Offset(25f, 40f), Offset(36f, 36f), 2.6f, StrokeCap.Round); drawLine(ink, Offset(75f, 40f), Offset(64f, 36f), 2.6f, StrokeCap.Round) }
            // нос и рот
            shape(ink) { moveTo(44f, 65f); quadraticTo(50f, 62f, 56f, 65f); quadraticTo(55f, 71f, 50f, 72f); quadraticTo(45f, 71f, 44f, 65f); close() }
            when (mood) {
                Mood.SAD -> drawArc(ink, 200f, 140f, false, Offset(44f, 76f), Size(12f, 6f), style = Stroke(2.2f, cap = StrokeCap.Round))
                Mood.HAPPY -> drawArc(ink, 20f, 140f, false, Offset(43f, 71f), Size(14f, 7f), style = Stroke(2.2f, cap = StrokeCap.Round))
                Mood.CHEER -> shape(Color(0xFFB3262E)) { moveTo(43f, 74f); quadraticTo(50f, 77f, 57f, 74f); quadraticTo(55f, 83f, 50f, 83f); quadraticTo(45f, 83f, 43f, 74f); close() }
            }
        }
    }
}

/** Реплика персонажа рядом с ним. */
@Composable
fun FoxSays(text: String, mood: Mood = Mood.HAPPY, size: Dp = 72.dp) = Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(10.dp), Alignment.CenterVertically) {
    Fox(mood, Modifier.size(size))
    Surface(shape = RoundedCornerShape(4.dp, 18.dp, 18.dp, 18.dp), color = MaterialTheme.colorScheme.surfaceContainer) { Text(text, Modifier.padding(14.dp, 10.dp), style = MaterialTheme.typography.bodyLarge) }
}

@Composable
fun Confetti(modifier: Modifier = Modifier) {
    val p = remember { Animatable(0f) }; LaunchedEffect(Unit) { p.animateTo(1f, tween(2600, easing = LinearEasing)) }
    val bits = remember { val r = Random(7); List(70) { floatArrayOf(r.nextFloat(), r.nextFloat() * .5f, r.nextFloat() * 6.28f, .6f + r.nextFloat() * .7f, r.nextFloat() - .5f, it.toFloat()) } }
    Canvas(modifier) { if (p.value < 1f) bits.forEach { b ->
        val t = ((p.value - b[1] * .5f) / .75f).coerceIn(0f, 1f); val x = (b[0] + b[4] * .25f * sin(t * 5 + b[2])) * size.width; val y = -20f + t * b[3] * size.height * 1.1f
        rotate(b[2] * 57 + t * 540 * sign(b[4]), Offset(x, y)) { drawRect(unitColors[b[5].toInt() % unitColors.size], Offset(x, y), Size(8.dp.toPx(), 13.dp.toPx() * abs(cos(t * 9 + b[2])) + 2f), alpha = if (t > .85f) (1 - t) / .15f else 1f) }
    } }
}
