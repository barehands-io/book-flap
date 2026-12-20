package io.barehands.bookflap.content

import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.IOException
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json

internal class BookContentLoader(private val assets: AssetManager) {
    private val json = Json { ignoreUnknownKeys = true }
    private val root = "BookContent/"

    fun load(): BookContent {
        val manifest = decode<BookManifest>("manifest.json")
        requireContent(
            manifest.schemaVersion == 1 &&
                manifest.id.isNotBlank() &&
                manifest.scenes.isNotEmpty() &&
                manifest.scenes.mapNotNull { it.storyPageId }.distinct().size == manifest.scenes.size &&
                manifest.scenes.map { it.id }.distinct().size == manifest.scenes.size,
            "The book manifest is unsupported or invalid.",
        )

        val catalog = decode<AssetCatalog>(manifest.assetCatalog)
        requireContent(
            catalog.schemaVersion == 1 &&
                catalog.pathBase == "bundle-root" &&
                catalog.assets.map { it.id }.distinct().size == catalog.assets.size,
            "The book asset catalog is invalid.",
        )
        val catalogById = catalog.assets.associateBy { it.id }

        val locales = manifest.locales.associate { entry ->
            val locale = decode<BookLocale>(entry.file)
            requireContent(locale.schemaVersion == 1 && locale.lang == entry.id, "Invalid locale ${entry.id}.")
            locale.lang to locale
        }
        requireContent(
            locales.size == manifest.locales.size && manifest.defaultLocale in locales,
            "The book is missing its default language.",
        )

        val pages = manifest.scenes.map { loadPage(it, catalogById, locales) }
        val ground = catalogById["environment-reader-meadow-extension"]
            ?.takeIf { it.available && it.type == "environment" }?.path?.let {
                try {
                    assets.open(root + safePath(it)).use(BitmapFactory::decodeStream)
                } catch (_: IOException) {
                    null
                }
            }
        return BookContent(manifest, pages, locales, ground)
    }

    private fun loadPage(
        sceneEntry: BookManifest.ManifestEntry,
        catalog: Map<String, AssetCatalog.Asset>,
        locales: Map<String, BookLocale>,
    ): BookContent.Page {
        val scene = decode<BookScene>(sceneEntry.file)
        requireContent(
            scene.schemaVersion == 1 &&
                scene.id == sceneEntry.id &&
                scene.storyPageId == sceneEntry.storyPageId &&
                scene.rendering.activeMode == "painted-panels",
            "Invalid painted scene: ${sceneEntry.file}.",
        )
        validateGeometry(scene)

        fun assetPath(id: String, type: String): String? {
            val asset = catalog[id]?.takeIf { it.type == type }
                ?: throw BookContentException("Unknown $type asset: $id")
            return asset.path?.takeIf { asset.available }?.let(::safePath)
        }

        val rendering = scene.rendering
        val panels = (rendering.languagePanelVariants.values + rendering.panelAssetId).distinct().associateWith { id ->
            val path = assetPath(id, "scene-panels") ?: throw BookContentException("Missing artwork: $id")
            val sheet = decodePanel(path, scene)
            try {
                BookContent.Panels(
                    crop(sheet, rendering.panels.closed, scene.id),
                    crop(sheet, rendering.panels.open, scene.id),
                )
            } finally {
                sheet.recycle()
            }
        }

        fun effect(id: String?): AudioItem.Recording {
            val path = id?.let { assetPath(it, "sound-effect") }
                ?: throw BookContentException("Missing sound effect in ${scene.id}.")
            return AudioItem.Recording(path)
        }

        val editions = locales.mapValues { (language, locale) ->
            val page = locale.pages.singleOrNull { it.id == scene.storyPageId }
                ?: throw BookContentException("Missing ${scene.storyPageId} in $language.")
            requireContent(page.closed.isNotEmpty() && page.open.isNotEmpty(), "Empty ${page.id} in $language.")
            val primary = scene.audio.languagePrimaryEffectIds[language] ?: scene.audio.primaryEffectId
            val targets = buildList {
                scene.layout.animalHotspot?.let { add(BookContent.SoundTarget(it, page.sound, effect(primary))) }
                scene.layout.chickHotspots.forEach {
                    add(BookContent.SoundTarget(it, page.reply, effect(scene.audio.secondaryEffectId)))
                }
            }
            fun resolve(step: BookLocale.AudioStep): AudioItem {
                val voice = locale.speechLang ?: language
                val invalid = "Invalid audio instruction in ${page.id}."
                requireContent(listOfNotNull(step.recordingId, step.effect, step.say).size == 1, invalid)
                return when {
                    step.recordingId != null -> assetPath(step.recordingId, "narration")?.let(AudioItem::Recording)
                        ?: step.fallbackText?.takeIf(String::isNotBlank)?.let { AudioItem.Speech(it, voice) }
                        ?: AudioItem.Unavailable(language == "ig")
                    !step.say.isNullOrBlank() -> AudioItem.Speech(step.say, voice)
                    step.effect == "primary" -> effect(primary)
                    step.effect == "secondary" -> effect(scene.audio.secondaryEffectId)
                    else -> throw BookContentException(invalid)
                }
            }
            val dialogue = if (page.showDialogue) page.audio.dialogue else emptyList()
            BookContent.Edition(
                locale, page, panels.getValue(rendering.languagePanelVariants[language] ?: rendering.panelAssetId),
                targets, page.audio.closed.map(::resolve),
                (page.audio.open + dialogue + page.audio.ending).map(::resolve),
            )
        }
        return BookContent.Page(scene, editions)
    }

    private inline fun <reified T> decode(path: String): T {
        val safePath = safePath(path)
        val source = try {
            assets.open(root + safePath).bufferedReader(Charsets.UTF_8).use { it.readText() }
        } catch (error: IOException) {
            throw BookContentException("Could not read book content: $path", error)
        }
        return try {
            json.decodeFromString<T>(source)
        } catch (error: SerializationException) {
            throw BookContentException("Invalid book content: $path", error)
        }
    }

    private fun decodePanel(path: String, scene: BookScene): Bitmap {
        val bitmap = try {
            assets.open(root + safePath(path)).use(BitmapFactory::decodeStream)
        } catch (error: IOException) {
            throw BookContentException("Could not read artwork: $path", error)
        } ?: throw BookContentException("Could not decode artwork: $path")
        if (bitmap.width != scene.rendering.sourceCanvas.width ||
            bitmap.height != scene.rendering.sourceCanvas.height
        ) {
            bitmap.recycle()
            throw BookContentException("Artwork dimensions do not match ${scene.id}.")
        }
        return bitmap
    }

    private fun crop(sheet: Bitmap, crop: List<Int>, sceneId: String): Bitmap {
        requireContent(
            crop.size == 4 &&
                crop[0] >= 0 && crop[1] >= 0 &&
                crop[2] > 0 && crop[3] > 0 &&
                crop[0] <= sheet.width - crop[2] &&
                crop[1] <= sheet.height - crop[3],
            "Invalid panel crop in $sceneId.",
        )
        return Bitmap.createBitmap(sheet, crop[0], crop[1], crop[2], crop[3])
    }

    private fun validateGeometry(scene: BookScene) {
        val layout = scene.layout
        val flap = scene.flap
        val rectangles = listOfNotNull(layout.closedHotspot, layout.openHotspot, layout.answerBounds, layout.animalHotspot) +
            layout.chickHotspots
        val points = flap.prototypeClipPolygon + listOf(flap.hinge.point)
        requireContent(
            layout.coordinates == "normalized-top-left" &&
                rectangles.all { rect ->
                    rect.size == 4 &&
                        rect[0] >= 0 && rect[1] >= 0 &&
                        rect[2] > 0 && rect[3] > 0 &&
                        rect[0] + rect[2] <= 1.000001 &&
                        rect[1] + rect[3] <= 1.000001
                } &&
                flap.prototypeClipPolygon.size >= 3 &&
                points.all { point -> point.size == 2 && point.all { it in 0.0..1.0 } } &&
                ((flap.hinge.edge == "bottom" && flap.motion.kind == "fold-down") ||
                    (flap.hinge.edge == "left" && flap.motion.kind == "swing-left")) &&
                flap.motion.durationMs > 0,
            "Invalid flap geometry in ${scene.id}.",
        )
    }

    private fun safePath(path: String): String {
        requireContent(
            path.isNotBlank() &&
                !path.startsWith('/') &&
                '\\' !in path &&
                path.split('/').none { it.isBlank() || it == "." || it == ".." },
            "Invalid book asset path: $path",
        )
        return path
    }

    private fun requireContent(condition: Boolean, message: String) {
        if (!condition) throw BookContentException(message)
    }
}
