package io.barehands.bookflap

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import io.barehands.bookflap.content.BookContent
import io.barehands.bookflap.content.BookContentException
import io.barehands.bookflap.content.BookContentLoader
import io.barehands.bookflap.reader.BookLoadError
import io.barehands.bookflap.reader.BookLoadingScreen
import io.barehands.bookflap.reader.BookReader
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

private val BookBackground = Color(0xFFFAF5E9)
private val BookInk = Color(0xFF4E4B32)
private val BookAccent = Color(0xFF52653E)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        WindowCompat.getInsetsController(window, window.decorView).apply {
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            hide(WindowInsetsCompat.Type.systemBars())
        }
        setContent {
            MaterialTheme(
                colorScheme = lightColorScheme(
                    primary = BookAccent,
                    onPrimary = Color.White,
                    background = BookBackground,
                    surface = BookBackground,
                    onSurface = BookInk,
                ),
            ) {
                Surface(Modifier.fillMaxSize(), color = BookBackground) {
                    BookFlapApp()
                }
            }
        }
    }
}

@androidx.compose.runtime.Composable
private fun BookFlapApp() {
    val context = LocalContext.current
    var content by remember { mutableStateOf<BookContent?>(null) }
    var error by remember { mutableStateOf<BookContentException?>(null) }
    var loading by remember { mutableStateOf(true) }
    var attempt by remember { mutableIntStateOf(0) }

    LaunchedEffect(context, attempt) {
        loading = true
        error = null
        try {
            content = withContext(Dispatchers.IO) {
                BookContentLoader(context.assets).load()
            }
        } catch (failure: BookContentException) {
            error = failure
        } finally {
            loading = false
        }
    }

    when {
        content != null -> BookReader(content = requireNotNull(content))
        loading -> BookLoadingScreen()
        error != null -> BookLoadError(error = requireNotNull(error)) {
            attempt += 1
        }
    }
}
