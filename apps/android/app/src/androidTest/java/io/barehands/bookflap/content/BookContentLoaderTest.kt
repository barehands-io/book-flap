package io.barehands.bookflap.content

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class BookContentLoaderTest {
    @Test
    fun loadsBushTextArtAndEnglishAudioFromTheOfflineBundle() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val content = BookContentLoader(context.assets).load()

        assertEquals(listOf("bush", "tree", "grass", "basket", "pen"), content.pages.map { it.scene.storyPageId })
        assertNotNull(content.ground)
        val bush = content.pages.first().editions
        val en = bush.getValue("en")
        val ig = bush.getValue("ig")
        assertEquals("Where is the hen?", en.page.closed.first())
        assertEquals("Ebee ka oke ọkpa nọ?", ig.page.closed.first())
        assertSame(en.panels, ig.panels)
        assertEquals(1076, en.panels.closed.width)
        assertEquals(532, en.panels.closed.height)
        assertEquals(1076, en.panels.open.width)
        assertEquals(702, en.panels.open.height)
        assertTrue(en.ending.isEmpty())

        for (edition in content.pages.flatMap { it.editions.values }) {
            val clips = edition.closedAudio + edition.openAudio + edition.soundTargets.map { it.clip }
            for (clip in clips.filterIsInstance<AudioItem.Recording>()) {
                context.assets.openFd("BookContent/${clip.path}").use { assertTrue(it.length > 0) }
            }
        }
    }

    @Test
    fun coopUsesLocalizedArtEndingsAndSeparateChickSounds() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val coop = BookContentLoader(context.assets).load().pages.last()
        val en = coop.editions.getValue("en")
        val ig = coop.editions.getValue("ig")
        assertNotSame(en.panels, ig.panels)
        assertEquals(listOf("Cheep! Cheep! Cheep!", "The End."), en.ending)
        assertEquals(listOf("Leekwa ụmụ ọkụkọ ndị ahụ!", "Chii! Chii! Chii!", "Ọgwụgwụ."), ig.ending)
        assertEquals(AudioItem.Speech("Ọgwụgwụ.", "ig-NG"), ig.openAudio.last())
        assertTrue(en.soundTargets.first().clip.path.endsWith("sound-hen-cluck.mp3"))
        assertTrue(ig.soundTargets.first().clip.path.endsWith("sound-rooster-crow.mp3"))
        for (edition in listOf(en, ig)) {
            val chicks = edition.soundTargets.drop(1)
            assertEquals(3, chicks.size)
            assertTrue(chicks.all { it.clip.path.endsWith("sound-chicks-cheep.mp3") })
            assertEquals(chicks.first().clip, edition.openAudio[edition.openAudio.lastIndex - 1])
        }
    }
}
