package io.barehands.bookflap.reader

import android.content.Context
import android.provider.Settings
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.unit.TextUnit
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import io.barehands.bookflap.R
import io.barehands.bookflap.audio.BookAudioPlayer
import io.barehands.bookflap.content.BookContent
import io.barehands.bookflap.content.BookLocale
import kotlinx.coroutines.delay

private val SceneBackground = Color(0xFFFAF5E9)
private val SceneInk = Color(0xFF4E4B32)
private val SceneAccent = Color(0xFF52653E)
private val StoryInk = Color(0xFF583213)
private val StoryFont = FontFamily(Font(R.font.literata, FontWeight.Medium))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun BookReader(content: BookContent) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val preferences = remember(context) {
        context.getSharedPreferences("book-flap", Context.MODE_PRIVATE)
    }
    val savedLocale = preferences.getString("bookLanguage", content.manifest.defaultLocale)
        ?.takeIf(content.locales::containsKey)
        ?: content.manifest.defaultLocale
    var localeId by rememberSaveable { mutableStateOf(savedLocale) }
    val locale = content.locales.getValue(localeId)
    val page = content.editions.getValue(localeId)
    val audio = remember(context) { BookAudioPlayer(context) }
    var phase by rememberSaveable { mutableStateOf(FlapPhase.Closed) }
    var transitionId by remember { mutableIntStateOf(0) }
    var elapsedMs by remember { mutableLongStateOf(0L) }
    var showingReadingSheet by remember { mutableStateOf(false) }
    val reduceMotion = remember(context) {
        Settings.Global.getFloat(
            context.contentResolver,
            Settings.Global.ANIMATOR_DURATION_SCALE,
            1f,
        ) == 0f
    }
    val currentPhase by rememberUpdatedState(phase)

    DisposableEffect(lifecycleOwner, audio) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_STOP) {
                audio.stop()
                phase = when (currentPhase) {
                    FlapPhase.Opening, FlapPhase.Open -> FlapPhase.Open
                    FlapPhase.Closing, FlapPhase.Closed -> FlapPhase.Closed
                }
                transitionId += 1
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
            audio.close()
        }
    }

    LaunchedEffect(phase, transitionId, reduceMotion) {
        if (phase != FlapPhase.Opening && phase != FlapPhase.Closing) return@LaunchedEffect
        if (reduceMotion) {
            phase = if (phase == FlapPhase.Opening) FlapPhase.Open else FlapPhase.Closed
            return@LaunchedEffect
        }
        val opening = phase == FlapPhase.Opening
        val duration = if (opening) content.scene.flap.motion.durationMs else 450
        val start = withFrameNanos { it }
        do {
            val now = withFrameNanos { it }
            elapsedMs = (now - start) / 1_000_000L
        } while (elapsedMs < duration)
        phase = if (opening) FlapPhase.Open else FlapPhase.Closed
    }

    BoxWithConstraints(
        Modifier
            .fillMaxSize()
            .background(SceneBackground),
    ) {
        val narrowPortrait = maxWidth <= 650.dp && maxHeight > maxWidth
        LaunchedEffect(narrowPortrait) {
            if (narrowPortrait) {
                audio.stop()
                phase = when (phase) {
                    FlapPhase.Opening, FlapPhase.Open -> FlapPhase.Open
                    FlapPhase.Closing, FlapPhase.Closed -> FlapPhase.Closed
                }
                transitionId += 1
            }
        }

        if (narrowPortrait) {
            TurnSidewaysPrompt()
        } else {
            Column(
                Modifier
                    .fillMaxSize()
                    .padding(horizontal = 12.dp, vertical = 6.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                ReaderHeader(
                    content = content,
                    locale = locale,
                    onSelectLocale = { selected ->
                        if (selected != localeId) {
                            audio.stop()
                            phase = FlapPhase.Closed
                            elapsedMs = 0L
                            transitionId += 1
                            localeId = selected
                            preferences.edit().putString("bookLanguage", selected).apply()
                        }
                    },
                )
                BoxWithConstraints(
                    Modifier
                        .weight(1f)
                        .fillMaxWidth(),
                    contentAlignment = Alignment.Center,
                ) {
                    val sceneWidth = minOf(maxWidth, maxHeight * 1.95f)
                    val sceneHeight = sceneWidth / 1.95f
                    val frame = flapFrame(phase, elapsedMs, content.scene.flap.motion.durationMs)
                    Box(
                        Modifier
                            .width(sceneWidth)
                            .height(sceneHeight)
                            .shadow(10.dp, RoundedCornerShape(18.dp), ambientColor = StoryInk.copy(alpha = 0.14f))
                            .clip(RoundedCornerShape(18.dp)),
                    ) {
                        PaintedBushScene(
                            content = content,
                            locale = locale,
                            page = page,
                            phase = phase,
                            frame = frame,
                            onAnimal = { audio.playAnimal(content, locale) },
                            onToggle = {
                                if (phase == FlapPhase.Closed) {
                                    audio.read(content, locale, page, open = true)
                                    phase = if (reduceMotion) FlapPhase.Open else FlapPhase.Opening
                                } else if (phase == FlapPhase.Open) {
                                    audio.stop()
                                    phase = if (reduceMotion) FlapPhase.Closed else FlapPhase.Closing
                                }
                                elapsedMs = 0L
                            },
                        )
                    }
                }
                ReaderFooter(
                    content = content,
                    locale = locale,
                    phase = phase,
                    audio = audio,
                    onReadText = {
                        audio.stop()
                        showingReadingSheet = true
                    },
                    onAgain = {
                        if (phase == FlapPhase.Open) {
                            audio.stop()
                            phase = if (reduceMotion) FlapPhase.Closed else FlapPhase.Closing
                            elapsedMs = 0L
                        }
                    },
                )
            }
        }

        if (showingReadingSheet) {
            ModalBottomSheet(
                onDismissRequest = { showingReadingSheet = false },
                containerColor = SceneBackground,
                contentColor = SceneInk,
            ) {
                Column(
                    Modifier
                        .fillMaxWidth()
                        .heightIn(max = 560.dp)
                        .verticalScroll(rememberScrollState())
                        .padding(horizontal = 24.dp, vertical = 12.dp),
                ) {
                    Text("Read text", style = MaterialTheme.typography.titleLarge)
                    Spacer(Modifier.height(16.dp))
                    page.closed.forEach { StoryLine(it, 20.sp) }
                    if (phase == FlapPhase.Open) {
                        Spacer(Modifier.height(20.dp))
                        page.open.forEach { StoryLine(it, 20.sp, bold = true) }
                        StoryLine(page.sound, 19.sp)
                    }
                    Spacer(Modifier.height(20.dp))
                    Button(
                        onClick = { showingReadingSheet = false },
                        modifier = Modifier.align(Alignment.End),
                    ) {
                        Text(if (locale.lang == "ig") "Mechie" else "Done")
                    }
                }
            }
        }
    }
}

@Composable
private fun ReaderHeader(
    content: BookContent,
    locale: BookLocale,
    onSelectLocale: (String) -> Unit,
) {
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 44.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = locale.title,
            modifier = Modifier.weight(1f),
            color = SceneInk,
            fontSize = 17.sp,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Text(
            text = "${content.sceneIndex + 1} / ${content.manifest.scenes.size}",
            color = SceneInk,
            fontSize = 13.sp,
        )
        Spacer(Modifier.width(6.dp))
        content.locales.values.forEach { option ->
            TextButton(
                onClick = { onSelectLocale(option.lang) },
                modifier = Modifier.semantics { role = Role.Tab },
            ) {
                Text(
                    text = option.name,
                    color = if (option.lang == locale.lang) SceneAccent else SceneInk,
                    fontWeight = if (option.lang == locale.lang) FontWeight.Bold else FontWeight.Normal,
                    fontSize = 13.sp,
                )
            }
        }
    }
}

@Composable
private fun ReaderFooter(
    content: BookContent,
    locale: BookLocale,
    phase: FlapPhase,
    audio: BookAudioPlayer,
    onReadText: () -> Unit,
    onAgain: () -> Unit,
) {
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 52.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        ArrowButton(label = locale.ui["back"] ?: "Back", symbol = "‹", enabled = false) {}
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(5.dp),
        ) {
            repeat(content.manifest.scenes.size) { index ->
                Box(
                    Modifier
                        .size(8.dp)
                        .clip(CircleShape)
                        .background(if (index == content.sceneIndex) SceneAccent else SceneAccent.copy(alpha = 0.25f)),
                )
            }
        }
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            TextButton(onClick = onReadText) {
                Text("Aa", color = SceneInk, fontSize = 14.sp)
            }
            if (audio.notice != null) {
                Text(
                    text = audio.notice.orEmpty(),
                    color = SceneInk,
                    fontSize = 10.sp,
                    maxLines = 2,
                    modifier = Modifier.width(110.dp),
                )
            }
            if (audio.isReading) {
                Button(onClick = audio::stop) { Text(if (locale.lang == "ig") "Kwụsị" else "Stop") }
            } else {
                Button(
                    onClick = { audio.read(content, locale, content.editions.getValue(locale.lang), phase != FlapPhase.Closed) },
                ) {
                    Text(locale.ui["read"] ?: "Read to me", fontSize = 12.sp)
                }
            }
            if (phase == FlapPhase.Open) {
                TextButton(onClick = onAgain) {
                    Text("↻ ${locale.ui["again"] ?: "Again"}", color = SceneInk, fontSize = 12.sp)
                }
            }
        }
        ArrowButton(label = locale.ui["next"] ?: "Next", symbol = "›", enabled = false) {}
    }
}

@Composable
private fun ArrowButton(label: String, symbol: String, enabled: Boolean, onClick: () -> Unit) {
    IconButton(
        onClick = onClick,
        enabled = enabled,
        modifier = Modifier
            .size(52.dp)
            .background(
                color = if (enabled) SceneAccent else SceneAccent.copy(alpha = 0.35f),
                shape = CircleShape,
            )
            .semantics { contentDescription = label },
    ) {
        Text(symbol, color = Color.White, fontSize = 32.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun PaintedBushScene(
    content: BookContent,
    locale: BookLocale,
    page: BookLocale.Page,
    phase: FlapPhase,
    frame: FlapFrame,
    onAnimal: () -> Unit,
    onToggle: () -> Unit,
) {
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val width = maxWidth
        val height = maxHeight
        val closedImage = remember(content.closedPanel) { content.closedPanel.asImageBitmap() }
        val openImage = remember(content.openPanel) { content.openPanel.asImageBitmap() }
        val flapShape = remember(content.scene.flap.prototypeClipPolygon) {
            PolygonShape(content.scene.flap.prototypeClipPolygon)
        }
        val questionSize = (width.value * if (locale.lang == "ig") 0.031f else 0.0355f).sp
        val questionX = width * 0.055f
        val questionY = height * 0.075f

        SceneImage(openImage)
        SceneImage(closedImage, Modifier.graphicsLayer { alpha = frame.closedOpacity })
        if (frame.foldOpacity > 0f) {
            SceneImage(
                closedImage,
                Modifier
                    .graphicsLayer {
                        transformOrigin = TransformOrigin(
                            content.scene.flap.hinge.point[0].toFloat(),
                            content.scene.flap.hinge.point[1].toFloat(),
                        )
                        rotationX = frame.rotationDegrees
                        cameraDistance = 1800.dp.toPx()
                        alpha = if (frame.rotationDegrees <= -90f) 0f else frame.foldOpacity
                    }
                    .clip(flapShape),
            )
        }

        Column(
            Modifier
                .offset(x = questionX, y = questionY)
                .width(width * 0.43f),
            verticalArrangement = Arrangement.spacedBy(
                width * (if (locale.lang == "ig") 0.031f else 0.0355f) * 0.18f,
            ),
        ) {
            page.closed.forEachIndexed { index, text ->
                StoryLine(
                    text = text,
                    size = if (index == 0) questionSize else questionSize * 0.86f,
                    lineHeight = 1.25f,
                )
            }
        }

        if (frame.answerOpacity > 0f) {
            val bounds = content.scene.layout.answerBounds
            Column(
                Modifier
                    .offset(x = width * bounds[0].toFloat(), y = height * bounds[1].toFloat())
                    .width(width * bounds[2].toFloat())
                    .height(height * bounds[3].toFloat())
                    .graphicsLayer {
                        alpha = frame.answerOpacity
                        translationY = 4.dp.toPx() * (1f - frame.answerOpacity)
                    }
                    .padding(horizontal = width * 0.015f, vertical = width * 0.005f)
                    .semantics {
                        if (phase != FlapPhase.Open) hideFromAccessibility()
                    },
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.Center,
            ) {
                page.open.forEachIndexed { index, text ->
                    StoryLine(
                        text = text,
                        size = (width.value * if (index == 0) {
                            if (locale.lang == "ig") 0.0185f else 0.0225f
                        } else {
                            if (locale.lang == "ig") 0.035f else 0.042f
                        }).sp,
                        bold = index > 0,
                        lineHeight = if (index > 0) 1.2f else 1.25f,
                    )
                }
                StoryLine(
                    text = page.sound,
                    size = (width.value * if (locale.lang == "ig") 0.027f else 0.030f).sp,
                    lineHeight = 1.3f,
                )
            }
        }

        val opened = phase == FlapPhase.Open
        val animal = content.scene.layout.animalHotspot
        if (opened && animal != null) {
            Box(
                Modifier
                    .offset(width * animal[0].toFloat(), height * animal[1].toFloat())
                    .size(width * animal[2].toFloat(), height * animal[3].toFloat())
                    .semantics { contentDescription = page.sound }
                    .clickable(role = Role.Button, onClick = onAnimal),
            )
        }
        val bounds = if (opened) content.scene.layout.openHotspot else content.scene.layout.closedHotspot
        val targetWidth = maxOf(width * bounds[2].toFloat(), 44.dp)
        val targetHeight = maxOf(height * bounds[3].toFloat(), 44.dp)
        val closeLabel = if (locale.lang == "ig") "Mechie mkpuchi ahụ" else "Close the flap"
        val flapLabel = locale.ui["lift"] ?: "Lift the flap!"
        Box(
            Modifier
                .offset(
                    x = width * bounds[0].toFloat() +
                        (width * bounds[2].toFloat() - targetWidth) / 2f,
                    y = height * bounds[1].toFloat() +
                        (height * bounds[3].toFloat() - targetHeight) / 2f,
                )
                .size(targetWidth, targetHeight)
                .semantics {
                    contentDescription = if (opened) closeLabel else flapLabel
                    stateDescription = if (opened) "Expanded" else "Collapsed"
                    role = Role.Button
                }
                .clickable(
                    enabled = phase == FlapPhase.Closed || phase == FlapPhase.Open,
                    role = Role.Button,
                    onClick = onToggle,
                ),
        )
    }
}

@Composable
private fun SceneImage(image: ImageBitmap, modifier: Modifier = Modifier) {
    Image(
        bitmap = image,
        contentDescription = null,
        contentScale = ContentScale.FillBounds,
        modifier = modifier.fillMaxSize(),
    )
}

@Composable
private fun StoryLine(
    text: String,
    size: TextUnit,
    bold: Boolean = false,
    lineHeight: Float = 1.25f,
) {
    Text(
        text = text,
        color = StoryInk,
        fontFamily = StoryFont,
        fontWeight = if (bold) FontWeight.Bold else FontWeight.Medium,
        fontSize = size,
        lineHeight = size * lineHeight,
        textAlign = TextAlign.Center,
        modifier = Modifier.fillMaxWidth(),
    )
}

private class PolygonShape(private val points: List<List<Double>>) : Shape {
    override fun createOutline(
        size: Size,
        layoutDirection: LayoutDirection,
        density: androidx.compose.ui.unit.Density,
    ): Outline {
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

@Composable
private fun TurnSidewaysPrompt() {
    Column(
        Modifier
            .fillMaxSize()
            .padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text("↻", color = SceneAccent, fontSize = 64.sp)
        Spacer(Modifier.height(12.dp))
        Text(
            text = "Turn your device sideways",
            color = SceneInk,
            style = MaterialTheme.typography.titleLarge,
            textAlign = TextAlign.Center,
        )
    }
}

@Composable
internal fun BookLoadingScreen() {
    Box(Modifier.fillMaxSize().background(SceneBackground), contentAlignment = Alignment.Center) {
        Text("Loading the book…", color = SceneInk)
    }
}

@Composable
internal fun BookLoadError(error: Exception, retry: () -> Unit) {
    Column(
        Modifier
            .fillMaxSize()
            .background(SceneBackground)
            .padding(24.dp),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text("Could not load the book", color = SceneInk, style = MaterialTheme.typography.titleLarge)
        Spacer(Modifier.height(12.dp))
        Text(error.message ?: "The bundled book content is invalid.", color = SceneInk, textAlign = TextAlign.Center)
        Spacer(Modifier.height(16.dp))
        Button(onClick = retry) { Text("Try again") }
    }
}
