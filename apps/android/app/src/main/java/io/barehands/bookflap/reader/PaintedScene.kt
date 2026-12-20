package io.barehands.bookflap.reader

import android.graphics.Bitmap
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.*
import io.barehands.bookflap.R
import io.barehands.bookflap.content.BookContent
import io.barehands.bookflap.content.BookScene

private val StoryInk = Color(0xFF583213)
private val Moonlight = Color(0xFFFFF1BD)
private val StoryFont = FontFamily(Font(R.font.literata, FontWeight.Medium))

@Composable
internal fun BoxScope.PaintedBackdrop(panels: BookContent.Panels, scene: BookScene, ground: Bitmap?, extension: Dp) {
    // A tiny filtered preview also softens the margins on pre-Android 12 devices without RenderEffect.
    val backdrop = remember(panels) {
        Bitmap.createScaledBitmap(panels.closed, 24, 12, true).asImageBitmap()
    }
    Image(backdrop, null, Modifier.fillMaxSize().scale(1.12f).blur(28.dp), contentScale = ContentScale.Crop)
    val tint = when {
        scene.night -> Color(0xFF99B3D9)
        scene.storyPageId == "basket" -> Color(0xFFFFDBB8)
        else -> Color.White
    }
    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(extension + 24.dp).background(SceneAccent)) {
        if (ground != null) {
            Image(ground.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop,
                colorFilter = ColorFilter.tint(tint, BlendMode.Modulate))
        }
        if (scene.night) Box(Modifier.fillMaxSize().background(Color(0x590A2138)))
    }
}

@Composable
internal fun PaintedScene(
    modifier: Modifier,
    scene: BookScene,
    edition: BookContent.Edition,
    phase: FlapPhase,
    elapsedMs: Long,
    onSound: (BookContent.SoundTarget) -> Unit,
    onToggle: () -> Unit,
) {
    // Painted labels stay proportional to the panel; Read text uses the system font scale.
    CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density)) {
        BoxWithConstraints(modifier.clipToBounds()) {
            val width = maxWidth
            val height = maxHeight
            val door = scene.flap.motion.kind == "swing-left"
            val frame = flapFrame(phase, elapsedMs, scene.flap.motion.durationMs, door)
            val layout = scene.layout
            val locale = edition.locale
            val page = edition.page
            val igbo = locale.lang == "ig"
            val night = scene.night
            PaintedPanels(scene.flap, edition.panels, frame, door)

            // Keep the third question above the low star on wide phones.
            val questionWidth = if (night) minOf(width, height * 1.68f) else width
            val question = (questionWidth.value * if (igbo) 0.031f else if (night) 0.0335f else 0.0355f).sp
            val detail = question * if (night) 0.91f else 0.86f
            Column(
                Modifier.offset(width * if (night) 0.035f else 0.055f, height * if (night) 0.05f else 0.075f)
                    .width(width * if (night) 0.44f else 0.43f),
                verticalArrangement = Arrangement.spacedBy(detail.value.dp * 0.18f),
            ) {
                page.closed.forEachIndexed { index, text ->
                    StoryLine(text, if (index == 0) question else detail,
                        color = if (night) Moonlight else StoryInk, lines = 1)
                }
            }
            if (frame.answerOpacity > 0f) {
                Column(
                    Modifier.area(layout.answerBounds, width, height)
                        .graphicsLayer {
                            alpha = frame.answerOpacity
                            translationY = 4.dp.toPx() * (1f - frame.answerOpacity)
                        }
                        .padding(horizontal = width * if (night) 0.008f else 0.015f)
                        .semantics { if (phase != FlapPhase.Open) hideFromAccessibility() },
                    verticalArrangement = Arrangement.spacedBy(width * 0.0045f, Alignment.CenterVertically),
                ) {
                    page.open.forEachIndexed { index, text ->
                        val scale = when {
                            index == 0 -> if (night) 0.0305f else if (igbo) 0.0185f else 0.0225f
                            night -> if (igbo) 0.028f else 0.0325f
                            else -> if (igbo) 0.035f else 0.042f
                        }
                        StoryLine(text, (width.value * scale).sp, bold = index > 0,
                            lines = if (night && index > 0) 2 else 1)
                    }
                    val scale = if (night) 0.0245f else if (igbo) 0.027f else 0.030f
                    StoryLine(page.sound, (width.value * scale).sp, lines = if (night && igbo) 2 else 1)
                }
            }
            if (phase == FlapPhase.Open && edition.ending.isNotEmpty()) {
                Column(
                    Modifier.offset(width * 0.03f, height * 0.73f).width(width * 0.33f),
                    verticalArrangement = Arrangement.spacedBy(width * 0.004f),
                ) {
                    edition.ending.forEach {
                        val end = it == locale.ui["theEnd"]
                        StoryLine(it, (width.value * if (end) 0.0325f else 0.0215f).sp,
                            bold = end, color = Moonlight, lines = 1)
                    }
                }
            }

            val bounds = if (phase.revealsAnswer) layout.openHotspot else layout.closedHotspot
            if (phase == FlapPhase.Closed) {
                Box(Modifier.area(bounds, width, height)) {
                    val ax = width * bounds[2].toFloat() * if (door) 0.82f else 0.53f
                    val ay = height * bounds[3].toFloat() * if (door) 0.59f else 0.01f
                    Box(
                        Modifier.offset(ax - width * 0.019f, ay).size(width * 0.038f)
                            .background(if (door) SceneBackground else Color.Transparent, CircleShape)
                            .clearAndSetSemantics { },
                        contentAlignment = Alignment.Center,
                    ) {
                        BasicText(if (door) "←" else "↓", style = TextStyle(color = SceneInk,
                            fontSize = (width.value * 0.021f).sp, fontWeight = FontWeight.Bold))
                    }
                }
            }
            val close = if (igbo) "Mechie mkpuchi ahụ" else "Close the flap"
            Box(
                Modifier.area(bounds, width, height, 48.dp)
                    .semantics {
                        contentDescription = if (phase.revealsAnswer) close else locale.ui["lift"] ?: "Lift the flap!"
                        stateDescription = if (phase.revealsAnswer) "Expanded" else "Collapsed"
                    }.clickable(
                        enabled = !phase.moving,
                        onClickLabel = locale.ui[if (phase.revealsAnswer) "again" else "tap"],
                        role = Role.Button,
                        onClick = onToggle,
                    ),
            )
            if (phase == FlapPhase.Open) {
                // Later siblings win hit testing where the chicks overlap the adult.
                edition.soundTargets.forEach { target ->
                    Box(
                        Modifier.area(target.bounds, width, height, 48.dp)
                            .semantics { contentDescription = target.label }
                            .clickable(role = Role.Button) { onSound(target) },
                    )
                }
            }
        }
    }
}

private fun Modifier.area(bounds: List<Double>, width: Dp, height: Dp, minimum: Dp = 0.dp): Modifier {
    val w = width * bounds[2].toFloat()
    val h = height * bounds[3].toFloat()
    val targetWidth = maxOf(w, minimum)
    val targetHeight = maxOf(h, minimum)
    return offset(
        width * bounds[0].toFloat() + (w - targetWidth) / 2,
        height * bounds[1].toFloat() + (h - targetHeight) / 2,
    ).size(targetWidth, targetHeight)
}

@Composable
private fun PaintedPanels(flap: BookScene.Flap, panels: BookContent.Panels, frame: FlapFrame, door: Boolean) {
    val closed = remember(panels) { panels.closed.asImageBitmap() }
    val open = remember(panels) { panels.open.asImageBitmap() }
    val shape = remember(flap) { PolygonShape(flap.prototypeClipPolygon) }
    Box(Modifier.fillMaxSize().drawWithContent {
        // Mask the sprite sheet's pale seam without changing the coordinate space.
        clipRect(bottom = size.height * (1f - 4f / open.height)) { this@drawWithContent.drawContent() }
    }) {
        Image(open, null, Modifier.fillMaxSize(), contentScale = ContentScale.FillBounds)
        Image(closed, null, Modifier.fillMaxSize(), contentScale = ContentScale.FillBounds, alpha = frame.closedOpacity)
        if (frame.foldOpacity > 0f && frame.rotationDegrees > -90f) {
            Image(
                closed, null,
                Modifier.fillMaxSize().graphicsLayer {
                    transformOrigin = TransformOrigin(flap.hinge.point[0].toFloat(), flap.hinge.point[1].toFloat())
                    if (door) rotationY = frame.rotationDegrees else rotationX = frame.rotationDegrees
                    cameraDistance = 1800.dp.toPx()
                    alpha = frame.foldOpacity
                }.clip(shape),
                contentScale = ContentScale.FillBounds,
            )
        }
    }
}

@Composable
internal fun StoryLine(text: String, size: TextUnit, bold: Boolean = false, color: Color = StoryInk, lines: Int? = null) {
    BasicText(
        text, Modifier.fillMaxWidth(),
        style = TextStyle(
            color = color, fontFamily = StoryFont, fontWeight = if (bold) FontWeight.Bold else FontWeight.Medium,
            fontSize = size, lineHeight = 1.25.em, textAlign = TextAlign.Center,
        ),
        maxLines = lines ?: Int.MAX_VALUE,
        autoSize = if (lines == null) null else TextAutoSize.StepBased(size * 0.65f, size, 0.25.sp),
    )
}

private class PolygonShape(private val points: List<List<Double>>) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density): Outline {
        val path = Path().apply {
            points.forEachIndexed { index, point ->
                val x = (point[0] * size.width).toFloat()
                val y = (point[1] * size.height).toFloat()
                if (index == 0) moveTo(x, y) else lineTo(x, y)
            }
            close()
        }
        return Outline.Generic(path)
    }
}
