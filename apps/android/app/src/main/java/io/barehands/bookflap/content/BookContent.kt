package io.barehands.bookflap.content

import android.graphics.Bitmap
import kotlinx.serialization.Serializable

data class BookContent(
    val manifest: BookManifest,
    val pages: List<Page>,
    val locales: Map<String, BookLocale>,
    val ground: Bitmap?,
) {
    data class Page(val scene: BookScene, val editions: Map<String, Edition>)
    data class Panels(val closed: Bitmap, val open: Bitmap)
    data class SoundTarget(val bounds: List<Double>, val label: String, val clip: AudioItem.Recording)

    data class Edition(
        val locale: BookLocale,
        val page: BookLocale.Page,
        val panels: Panels,
        val soundTargets: List<SoundTarget>,
        val closedAudio: List<AudioItem>,
        val openAudio: List<AudioItem>,
    ) {
        val ending = buildList {
            if (page.showDialogue) addAll(listOf(page.ask, page.reply).filter(String::isNotBlank))
            if (page.audio.ending.isNotEmpty()) locale.ui["theEnd"]?.let(::add)
        }
    }
}

sealed interface AudioItem {
    data class Recording(val path: String) : AudioItem
    data class Speech(val text: String, val language: String) : AudioItem
    data class Unavailable(val isIgboSpeech: Boolean) : AudioItem
}

@Serializable
data class BookManifest(
    val schemaVersion: Int,
    val id: String,
    val defaultLocale: String,
    val assetCatalog: String,
    val locales: List<ManifestEntry>,
    val scenes: List<ManifestEntry>,
) {
    @Serializable
    data class ManifestEntry(
        val id: String,
        val file: String,
        val storyPageId: String? = null,
    )
}

@Serializable
data class AssetCatalog(
    val schemaVersion: Int,
    val pathBase: String,
    val assets: List<Asset>,
) {
    @Serializable
    data class Asset(
        val id: String,
        val type: String,
        val available: Boolean,
        val path: String? = null,
    )
}

@Serializable
data class BookScene(
    val schemaVersion: Int,
    val id: String,
    val storyPageId: String,
    val night: Boolean,
    val rendering: Rendering,
    val layout: Layout,
    val flap: Flap,
    val audio: Audio,
) {
    @Serializable
    data class Rendering(
        val activeMode: String,
        val panelAssetId: String,
        val languagePanelVariants: Map<String, String> = emptyMap(),
        val sourceCanvas: Canvas,
        val panels: Panels,
    )

    @Serializable
    data class Canvas(val width: Int, val height: Int)

    @Serializable
    data class Panels(val closed: List<Int>, val open: List<Int>)

    @Serializable
    data class Layout(
        val coordinates: String,
        val closedHotspot: List<Double>,
        val openHotspot: List<Double>,
        val animalHotspot: List<Double>? = null,
        val chickHotspots: List<List<Double>> = emptyList(),
        val answerBounds: List<Double>,
    )

    @Serializable
    data class Flap(
        val hinge: Hinge,
        val motion: Motion,
        val prototypeClipPolygon: List<List<Double>>,
    )

    @Serializable
    data class Hinge(val edge: String, val point: List<Double>)

    @Serializable
    data class Motion(val kind: String, val durationMs: Int)

    @Serializable
    data class Audio(
        val primaryEffectId: String,
        val secondaryEffectId: String? = null,
        val languagePrimaryEffectIds: Map<String, String> = emptyMap(),
    )
}

@Serializable
data class BookLocale(
    val schemaVersion: Int,
    val lang: String,
    val name: String,
    val title: String,
    val speechLang: String? = null,
    val ui: Map<String, String> = emptyMap(),
    val pages: List<Page>,
) {
    @Serializable
    data class Page(
        val id: String,
        val closed: List<String>,
        val open: List<String>,
        val sound: String,
        val ask: String = "",
        val reply: String = "",
        val showDialogue: Boolean = true,
        val audio: Audio,
    )

    @Serializable
    data class Audio(
        val closed: List<AudioStep> = emptyList(),
        val open: List<AudioStep> = emptyList(),
        val dialogue: List<AudioStep> = emptyList(),
        val ending: List<AudioStep> = emptyList(),
    )

    @Serializable
    data class AudioStep(
        val recordingId: String? = null,
        val fallbackText: String? = null,
        val say: String? = null,
        val effect: String? = null,
    )
}

internal class BookContentException(message: String, cause: Throwable? = null) :
    Exception(message, cause)
