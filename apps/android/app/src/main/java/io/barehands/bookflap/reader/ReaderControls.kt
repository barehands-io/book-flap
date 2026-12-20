package io.barehands.bookflap.reader

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Checkbox
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.toggleableState
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.barehands.bookflap.audio.BookAudioPlayer
import io.barehands.bookflap.content.BookContent
import io.barehands.bookflap.content.BookLocale

@Composable
internal fun ReaderOptions(
    modifier: Modifier,
    content: BookContent,
    locale: BookLocale,
    phase: FlapPhase,
    automatic: Boolean,
    onSelect: (String) -> Unit,
    onAutomatic: (Boolean) -> Unit,
    onReadText: () -> Unit,
    onAgain: () -> Unit,
) {
    var expanded by remember { mutableStateOf(false) }
    Box(modifier) {
        RoundControl("Book options", Control.Options, 48.dp) { expanded = true }
        DropdownMenu(expanded, onDismissRequest = { expanded = false }) {
            content.locales.values.forEach { language ->
                val current = locale.lang == language.lang
                DropdownMenuItem(
                    text = { Text(language.name) },
                    trailingIcon = { if (current) Text("✓") },
                    modifier = Modifier.semantics { selected = current },
                    onClick = {
                        expanded = false
                        onSelect(language.lang)
                    },
                )
            }
            DropdownMenuItem(
                text = { Text("Automatic narration") },
                trailingIcon = { Checkbox(checked = automatic, onCheckedChange = null) },
                modifier = Modifier.semantics {
                    role = Role.Checkbox
                    toggleableState = ToggleableState(automatic)
                },
                onClick = {
                    expanded = false
                    onAutomatic(!automatic)
                },
            )
            DropdownMenuItem(
                text = { Text("Read text") },
                onClick = {
                    expanded = false
                    onReadText()
                },
            )
            if (phase.revealsAnswer) {
                DropdownMenuItem(
                    text = { Text(locale.ui["again"] ?: "Again") },
                    enabled = !phase.moving,
                    onClick = {
                        expanded = false
                        onAgain()
                    },
                )
            }
        }
    }
}

@Composable
internal fun ReaderControls(
    modifier: Modifier,
    locale: BookLocale,
    index: Int,
    count: Int,
    compact: Boolean,
    phase: FlapPhase,
    audio: BookAudioPlayer,
    onBack: () -> Unit,
    onNext: () -> Unit,
    onRead: () -> Unit,
) {
    val arrow = if (compact) 60.dp else 84.dp
    val last = index == count - 1
    val restart = last && phase.revealsAnswer
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        RoundControl(locale.ui["back"] ?: "Back", Control.Back, arrow, index > 0, onBack)
        Column(
            Modifier.weight(1f),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(if (compact) 3.dp else 7.dp),
        ) {
            Row(
                Modifier.semantics { contentDescription = "${index + 1} / $count" },
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                repeat(count) {
                    Box(
                        Modifier.size(8.dp)
                            .background(if (it == index) SceneAccent else SceneBackground, CircleShape)
                            .border(1.dp, SceneAccent.copy(alpha = 0.3f), CircleShape),
                    )
                }
            }
            val stop = if (locale.lang == "ig") "Kwụsị" else "Stop reading"
            RoundControl(
                if (audio.isReading) stop else locale.ui["read"] ?: "Read to me",
                if (audio.isReading) Control.Stop else Control.Read,
                48.dp, onClick = onRead,
            )
            audio.notice?.let {
                Text(
                    it, fontSize = if (compact) 10.sp else 12.sp, lineHeight = if (compact) 11.sp else 14.sp,
                    maxLines = 2, textAlign = TextAlign.Center,
                    modifier = Modifier.background(SceneBackground, CircleShape).padding(horizontal = 8.dp)
                        .semantics { liveRegion = LiveRegionMode.Polite },
                )
            }
        }
        RoundControl(
            if (restart) locale.ui["restart"] ?: "Read it again" else locale.ui["next"] ?: "Next",
            if (restart) Control.Restart else Control.Next,
            arrow, !last || !phase.moving, onNext,
        )
    }
}

private enum class Control { Back, Next, Restart, Options, Stop, Read }

@Composable
private fun RoundControl(label: String, control: Control, side: Dp, enabled: Boolean = true, onClick: () -> Unit) {
    val navigation = control == Control.Back || control == Control.Next || control == Control.Restart
    val ink = if (navigation) Color.White else SceneAccent
    IconButton(
        onClick = onClick,
        enabled = enabled,
        modifier = Modifier.size(side)
            .alpha(if (enabled) 1f else 0.35f)
            .shadow(4.dp, CircleShape)
            .background(if (navigation) SceneAccent else SceneBackground.copy(alpha = 0.95f))
            .border(1.dp, Color.White.copy(alpha = 0.7f), CircleShape)
            .semantics { contentDescription = label },
    ) {
        Canvas(Modifier.size(side * 0.46f)) {
            val s = size.width
            fun point(x: Float, y: Float) = Offset(x * s, y * s)
            fun line(a: Offset, b: Offset, thickness: Float) =
                drawLine(ink, a, b, s * thickness, StrokeCap.Round)
            when (control) {
                Control.Options -> repeat(3) { drawCircle(ink, s * 0.1f, point(0.13f + 0.37f * it, 0.5f)) }
                Control.Stop -> drawRect(ink, point(0.14f, 0.14f), size * 0.72f)
                Control.Read -> {
                    drawPath(Path().apply {
                        moveTo(0f, s * 0.33f)
                        lineTo(s * 0.18f, s * 0.33f)
                        lineTo(s * 0.45f, s * 0.09f)
                        lineTo(s * 0.45f, s * 0.91f)
                        lineTo(s * 0.18f, s * 0.67f)
                        lineTo(0f, s * 0.67f)
                        close()
                    }, ink)
                    for (radius in listOf(0.32f, 0.52f)) {
                        drawArc(ink, -44f, 88f, false, point(0.44f - radius, 0.5f - radius),
                            size * (2 * radius), style = Stroke(s * 0.09f, cap = StrokeCap.Round))
                    }
                }
                Control.Restart -> {
                    drawArc(ink, 0f, 318f, false, point(0.1f, 0.1f), size * 0.8f,
                        style = Stroke(s * 0.13f, cap = StrokeCap.Round))
                    line(point(0.55f, 0.26f), point(0.84f, 0.26f), 0.13f)
                    line(point(0.84f, 0.26f), point(0.84f, -0.03f), 0.13f)
                }
                Control.Next, Control.Back -> {
                    val start = if (control == Control.Back) 0.68f else 0.32f
                    line(point(start, 0.1f), point(1 - start, 0.5f), 0.19f)
                    line(point(1 - start, 0.5f), point(start, 0.9f), 0.19f)
                }
            }
        }
    }
}
