package io.barehands.bookflap.reader

import android.content.Context
import android.provider.Settings
import androidx.compose.foundation.background
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.key.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.edit
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import io.barehands.bookflap.audio.BookAudioPlayer
import io.barehands.bookflap.content.BookContent

internal val SceneBackground = Color(0xFFFAF5E9)
internal val SceneInk = Color(0xFF4E4B32)
internal val SceneAccent = Color(0xFF52653E)

@Composable
internal fun BookReader(content: BookContent) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val preferences = remember(context) { context.getSharedPreferences("book-flap", Context.MODE_PRIVATE) }
    var localeId by rememberSaveable {
        mutableStateOf(preferences.getString("bookLanguage", null)?.takeIf(content.locales::containsKey)
            ?: content.manifest.defaultLocale)
    }
    var automatic by remember { mutableStateOf(preferences.getBoolean("bookAutomaticNarration", true)) }
    var index by rememberSaveable { mutableIntStateOf(0) }
    val page = content.pages[index]
    val scene = page.scene
    val edition = page.editions.getValue(localeId)
    val locale = edition.locale
    val audio = remember(context) { BookAudioPlayer(context) }
    var phase by rememberSaveable { mutableStateOf(FlapPhase.Closed) }
    var elapsedMs by remember { mutableLongStateOf(0L) }
    var showingReadingSheet by remember { mutableStateOf(false) }

    fun settle() {
        audio.stop()
        phase = phase.settled
    }

    fun toggle() {
        if (phase.moving) return
        if (phase == FlapPhase.Closed && automatic) audio.play(edition.openAudio) else audio.stop()
        elapsedMs = 0
        phase = if (phase == FlapPhase.Closed) FlapPhase.Opening else FlapPhase.Closing
        if (Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f) {
            phase = phase.settled
        }
    }

    fun goTo(destination: Int) {
        if (destination !in content.pages.indices || destination == index) return
        audio.stop()
        phase = FlapPhase.Closed
        index = destination
    }

    fun next() {
        when {
            index < content.pages.lastIndex -> goTo(index + 1)
            phase == FlapPhase.Closed -> toggle()
            phase == FlapPhase.Open -> goTo(0)
        }
    }

    fun readText() {
        settle()
        showingReadingSheet = true
    }

    DisposableEffect(lifecycleOwner, audio) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_STOP) settle()
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
            audio.close()
        }
    }

    LaunchedEffect(phase, index, localeId) {
        if (!phase.moving) return@LaunchedEffect
        val duration = if (phase == FlapPhase.Opening) scene.flap.motion.durationMs else 450
        val start = withFrameNanos { it }
        do {
            elapsedMs = (withFrameNanos { it } - start) / 1_000_000L
        } while (elapsedMs < duration)
        phase = phase.settled
    }

    // The artwork coordinates are always measured from the top left, even on RTL devices.
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        BoxWithConstraints(Modifier.fillMaxSize()) {
            if (maxWidth <= 650.dp && maxHeight > maxWidth) {
                LaunchedEffect(Unit) { settle() }
                TurnSidewaysPrompt()
                return@BoxWithConstraints
            }
            val compact = maxWidth > maxHeight && maxHeight <= 500.dp
            val insets = WindowInsets.safeDrawing.asPaddingValues()
            val bottom = insets.calculateBottomPadding()
            val right = insets.calculateRightPadding(LayoutDirection.Ltr)
            val controls = if (compact) 84.dp else 120.dp
            val available = maxOf(1.dp, maxHeight - bottom - controls)
            val width = minOf(maxWidth, available * if (compact) 2.1f else 1.95f)
            val height = minOf(available, width / 1.55f)
            val x = (maxWidth - width) / 2
            val y = (available - height) / 2
            val menuRight = right + if (compact) 12.dp else 20.dp
            val menuTop = maxOf(insets.calculateTopPadding(), if (compact) 10.dp else 16.dp)
            val clearance = when (scene.storyPageId) {
                "tree" -> 0.28f
                "basket" -> 0.18f
                "pen" -> 0.14f
                else -> 0f
            }
            val overArt = menuRight + 48.dp > x && menuTop + 48.dp > y
            val menuY = if (overArt && clearance > 0) maxOf(menuTop, y + height * clearance) else menuTop
            val focus = remember { FocusRequester() }
            LaunchedEffect(focus) { focus.requestFocus() }
            Box(
                Modifier.fillMaxSize().focusRequester(focus).onPreviewKeyEvent {
                    if (it.type != KeyEventType.KeyDown || showingReadingSheet) return@onPreviewKeyEvent false
                    when {
                        it.key == Key.DirectionLeft -> goTo(index - 1)
                        it.key == Key.DirectionRight -> next()
                        it.key == Key.T && it.isCtrlPressed -> readText()
                        else -> return@onPreviewKeyEvent false
                    }
                    true
                }.focusable(),
            ) {
                PaintedBackdrop(edition.panels, scene, content.ground, y + controls + bottom)
                PaintedScene(
                    Modifier.offset(x, y).size(width, height), scene, edition, phase, elapsedMs,
                    onSound = { audio.play(listOf(it.clip)) }, onToggle = ::toggle,
                )
                ReaderOptions(
                    Modifier.align(Alignment.TopEnd).offset(-menuRight, menuY),
                    content, locale, phase, automatic,
                    onSelect = {
                        if (it != localeId) {
                            audio.stop()
                            phase = FlapPhase.Closed
                            localeId = it
                            preferences.edit { putString("bookLanguage", it) }
                        }
                    },
                    onAutomatic = {
                        automatic = it
                        if (!it) audio.stop()
                        preferences.edit { putBoolean("bookAutomaticNarration", it) }
                    },
                    onReadText = ::readText, onAgain = ::toggle,
                )
                ReaderControls(
                    Modifier.align(Alignment.BottomCenter).fillMaxWidth()
                        .padding(start = insets.calculateLeftPadding(LayoutDirection.Ltr), end = right, bottom = bottom)
                        .padding(horizontal = if (compact) 12.dp else 24.dp).height(controls),
                    locale, index, content.pages.size, compact, phase, audio,
                    onBack = { goTo(index - 1) }, onNext = ::next,
                    onRead = {
                        if (audio.isReading) audio.stop()
                        else audio.play(if (phase.revealsAnswer) edition.openAudio else edition.closedAudio)
                    },
                )
            }
        }
    }
    if (showingReadingSheet) ReadingSheet(edition, phase == FlapPhase.Open) { showingReadingSheet = false }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ReadingSheet(edition: BookContent.Edition, open: Boolean, dismiss: () -> Unit) {
    ModalBottomSheet(onDismissRequest = dismiss, containerColor = SceneBackground, contentColor = SceneInk) {
        Column(
            Modifier.fillMaxWidth().heightIn(max = 560.dp).verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp, vertical = 12.dp),
        ) {
            Text("Read text", style = MaterialTheme.typography.titleLarge)
            Spacer(Modifier.height(16.dp))
            val page = edition.page
            page.closed.forEach { StoryLine(it, 20.sp) }
            if (open) {
                Spacer(Modifier.height(20.dp))
                page.open.forEach { StoryLine(it, 20.sp, bold = true) }
                StoryLine(page.sound, 19.sp)
                edition.ending.forEach { StoryLine(it, 20.sp) }
            }
            Spacer(Modifier.height(20.dp))
            Button(onClick = dismiss, modifier = Modifier.align(Alignment.End)) {
                Text(if (edition.locale.lang == "ig") "Mechie" else "Done")
            }
        }
    }
}

@Composable
private fun TurnSidewaysPrompt() {
    Column(
        Modifier.fillMaxSize().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text("↻", color = SceneAccent, fontSize = 64.sp)
        Spacer(Modifier.height(12.dp))
        Text("Turn your device sideways", color = SceneInk, style = MaterialTheme.typography.titleLarge,
            textAlign = TextAlign.Center)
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
        Modifier.fillMaxSize().background(SceneBackground).padding(24.dp),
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
