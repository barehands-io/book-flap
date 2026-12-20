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

        val sceneIndex = manifest.scenes.indexOfFirst { it.storyPageId == "bush" }
        requireContent(sceneIndex >= 0, "The bush page is missing from the book.")
        val sceneEntry = manifest.scenes[sceneIndex]
        val scene = decode<BookScene>(sceneEntry.file)
        requireContent(
            scene.schemaVersion == 1 &&
                scene.id == sceneEntry.id &&
                scene.storyPageId == "bush" &&
                scene.rendering.activeMode == "painted-panels",
            "The bush scene is invalid or does not use approved painted panels.",
        )
        validateGeometry(scene)

        val panelId = scene.rendering.languagePanelVariants[manifest.defaultLocale]
            ?: scene.rendering.panelAssetId
        val panel = catalogById[panelId]
        requireContent(
            panel != null && panel.type == "scene-panels" && panel.available && panel.path != null,
            "Required bush artwork is missing: $panelId",
        )
        val panelPath = panel?.path ?: throw BookContentException("Required bush artwork is missing: $panelId")
        val sheet = decodePanel(panelPath, scene)
        val closed: Bitmap
        val open: Bitmap
        try {
            closed = crop(sheet, scene.rendering.panels.closed, scene.id)
            open = crop(sheet, scene.rendering.panels.open, scene.id)
        } finally {
            sheet.recycle()
        }

        val editions = locales.mapValues { (language, locale) ->
            locale.pages.singleOrNull { it.id == scene.storyPageId }
                ?: throw BookContentException("The bush page is missing from $language.")
        }
        return BookContent(
            manifest = manifest,
            scene = scene,
            editions = editions,
            locales = locales,
            assets = catalogById,
            closedPanel = closed,
            openPanel = open,
            sceneIndex = sceneIndex,
        )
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
            throw BookContentException("Could not read bush artwork: $path", error)
        } ?: throw BookContentException("Could not decode bush artwork: $path")
        if (bitmap.width != scene.rendering.sourceCanvas.width ||
            bitmap.height != scene.rendering.sourceCanvas.height
        ) {
            bitmap.recycle()
            throw BookContentException("Bush artwork dimensions do not match the scene.")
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
        val rectangles = listOfNotNull(layout.closedHotspot, layout.openHotspot, layout.answerBounds, layout.animalHotspot)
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
                flap.hinge.edge == "bottom" &&
                flap.motion.kind == "fold-down" &&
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
