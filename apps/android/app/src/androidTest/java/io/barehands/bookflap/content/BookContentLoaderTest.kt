package io.barehands.bookflap.content

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class BookContentLoaderTest {
    @Test
    fun loadsBushTextArtAndEnglishAudioFromTheOfflineBundle() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val content = BookContentLoader(context.assets).load()

        assertEquals("bush", content.scene.storyPageId)
        assertEquals("Where is the hen?", content.editions.getValue("en").closed.first())
        assertEquals("Ebee ka oke ọkpa nọ?", content.editions.getValue("ig").closed.first())
        assertEquals(1076, content.closedPanel.width)
        assertEquals(532, content.closedPanel.height)
        assertEquals(1076, content.openPanel.width)
        assertEquals(702, content.openPanel.height)

        val narrationId = content.editions.getValue("en").audio.closed.single().recordingId
        val narration = requireNotNull(content.assets[narrationId])
        context.assets.openFd("BookContent/${narration.path}").use {
            assertTrue(it.length > 0)
        }
    }
}
