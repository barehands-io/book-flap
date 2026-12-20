package io.barehands.bookflap.audio

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.barehands.bookflap.content.BookContent
import io.barehands.bookflap.content.BookLocale
import java.util.Locale

internal class BookAudioPlayer(context: Context) {
    private sealed interface AudioItem {
        data class Recording(val path: String) : AudioItem
        data class Speech(val text: String, val language: String) : AudioItem
        data class Unavailable(val isIgboSpeech: Boolean = false) : AudioItem
    }

    private data class PendingSpeech(val text: String, val language: String, val token: Int, val index: Int)

    private val appContext = context.applicationContext
    private val audioManager = appContext.getSystemService(AudioManager::class.java)
    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var generation = 0
    private var pendingSpeech: PendingSpeech? = null
    private var textToSpeechReady = false
    private var textToSpeechFailed = false
    private var closed = false
    private var items: List<AudioItem> = emptyList()

    var isReading by mutableStateOf(false)
        private set
    var notice by mutableStateOf<String?>(null)
        private set

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        if (change < 0) handler.post { stop() }
    }

    private val textToSpeech = TextToSpeech(appContext) { status ->
        handler.post {
            textToSpeechReady = status == TextToSpeech.SUCCESS
            textToSpeechFailed = !textToSpeechReady
            val pending = pendingSpeech
            if (pending != null) {
                pendingSpeech = null
                if (textToSpeechReady) speak(pending) else finishItem(pending.token, pending.index, false)
            }
        }
    }

    init {
        textToSpeech.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) = Unit

            override fun onDone(utteranceId: String?) {
                finishUtterance(utteranceId, true)
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                finishUtterance(utteranceId, false)
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                finishUtterance(utteranceId, false)
            }
        })
    }

    fun read(book: BookContent, locale: BookLocale, page: BookLocale.Page, open: Boolean) {
        val steps = if (open) {
            page.audio.open +
                (if (page.showDialogue) page.audio.dialogue else emptyList()) +
                page.audio.ending
        } else {
            page.audio.closed
        }
        play(book, locale, steps)
    }

    fun playAnimal(book: BookContent, locale: BookLocale) {
        play(book, locale, listOf(BookLocale.AudioStep(effect = "primary")))
    }

    private fun play(book: BookContent, locale: BookLocale, steps: List<BookLocale.AudioStep>) {
        stop()
        items = steps.map { resolve(book, locale, it) }
        isReading = items.isNotEmpty()
        if (isReading) {
            requestAudioFocus()
            playItem(generation, 0)
        }
    }

    fun stop() {
        generation += 1
        pendingSpeech = null
        isReading = false
        notice = null
        player?.run {
            setOnCompletionListener(null)
            setOnErrorListener(null)
            release()
        }
        player = null
        textToSpeech.stop()
        abandonAudioFocus()
    }

    fun close() {
        if (closed) return
        stop()
        closed = true
        textToSpeech.shutdown()
    }

    private fun resolve(
        book: BookContent,
        locale: BookLocale,
        step: BookLocale.AudioStep,
    ): AudioItem {
        val language = locale.speechLang ?: locale.lang
        step.recordingId?.let { id ->
            val asset = book.assets[id]
            if (asset?.available == true && asset.path != null) return AudioItem.Recording(asset.path)
            step.fallbackText?.takeIf(String::isNotBlank)?.let {
                return AudioItem.Speech(it, language)
            }
            return AudioItem.Unavailable(isIgboSpeech = language.startsWith("ig"))
        }
        step.say?.takeIf(String::isNotBlank)?.let { return AudioItem.Speech(it, language) }
        step.effect?.let { effect ->
            val id = when (effect) {
                "primary" -> book.scene.audio.primaryEffectId
                "secondary" -> book.scene.audio.secondaryEffectId
                else -> null
            }
            val asset = id?.let(book.assets::get)
            if (asset?.available == true && asset.path != null) return AudioItem.Recording(asset.path)
        }
        return AudioItem.Unavailable()
    }

    private fun playItem(token: Int, index: Int) {
        if (token != generation) return
        if (index >= items.size) {
            isReading = false
            abandonAudioFocus()
            return
        }
        when (val item = items[index]) {
            is AudioItem.Recording -> playRecording(item.path, token, index)
            is AudioItem.Speech -> {
                if (textToSpeechReady) {
                    speak(PendingSpeech(item.text, item.language, token, index))
                } else if (textToSpeechFailed) {
                    failSpeech(item.language)
                    finishItem(token, index, false)
                } else {
                    pendingSpeech = PendingSpeech(item.text, item.language, token, index)
                }
            }
            is AudioItem.Unavailable -> {
                notice = if (item.isIgboSpeech) {
                    "An Igbo narration voice is not available on this device."
                } else {
                    "Some audio is unavailable."
                }
                playItem(token, index + 1)
            }
        }
    }

    private fun playRecording(path: String, token: Int, index: Int) {
        var mediaPlayer: MediaPlayer? = null
        try {
            val clip = MediaPlayer()
            mediaPlayer = clip
            player = clip
            appContext.assets.openFd("BookContent/$path").use { descriptor ->
                clip.setDataSource(descriptor.fileDescriptor, descriptor.startOffset, descriptor.length)
            }
            clip.apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                setOnCompletionListener { finishItem(token, index, true) }
                setOnErrorListener { _, _, _ ->
                    finishItem(token, index, false)
                    true
                }
                prepare()
                start()
            }
        } catch (_: java.io.IOException) {
            mediaPlayer?.release()
            player = null
            finishItem(token, index, false)
        } catch (_: IllegalStateException) {
            mediaPlayer?.release()
            player = null
            finishItem(token, index, false)
        }
    }

    private fun speak(pending: PendingSpeech) {
        val locale = Locale.forLanguageTag(pending.language)
        val availability = textToSpeech.isLanguageAvailable(locale)
        if (availability < TextToSpeech.LANG_AVAILABLE) {
            failSpeech(pending.language)
            finishItem(pending.token, pending.index, false)
            return
        }
        textToSpeech.language = locale
        if (locale.language == "ig" && textToSpeech.voice?.locale?.language != "ig") {
            failSpeech(pending.language)
            finishItem(pending.token, pending.index, false)
            return
        }
        val id = "${pending.token}:${pending.index}"
        val result = textToSpeech.speak(pending.text, TextToSpeech.QUEUE_FLUSH, null, id)
        if (result == TextToSpeech.ERROR) finishItem(pending.token, pending.index, false)
    }

    private fun finishUtterance(utteranceId: String?, success: Boolean) {
        val parts = utteranceId?.split(':') ?: return
        val token = parts.getOrNull(0)?.toIntOrNull() ?: return
        val index = parts.getOrNull(1)?.toIntOrNull() ?: return
        handler.post { finishItem(token, index, success) }
    }

    private fun finishItem(token: Int, index: Int, success: Boolean) {
        if (token != generation) return
        player?.run {
            setOnCompletionListener(null)
            setOnErrorListener(null)
            release()
        }
        player = null
        if (!success) {
            val item = items.getOrNull(index)
            if (item is AudioItem.Speech) failSpeech(item.language)
            else notice = "Some audio is unavailable."
        }
        playItem(token, index + 1)
    }

    private fun failSpeech(language: String) {
        notice = if (language.startsWith("ig")) {
            "An Igbo narration voice is not available on this device."
        } else {
            "Some audio is unavailable."
        }
    }

    private fun requestAudioFocus() {
        @Suppress("DEPRECATION")
        audioManager.requestAudioFocus(
            focusListener,
            AudioManager.STREAM_MUSIC,
            AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK,
        )
    }

    private fun abandonAudioFocus() {
        @Suppress("DEPRECATION")
        audioManager.abandonAudioFocus(focusListener)
    }

}
