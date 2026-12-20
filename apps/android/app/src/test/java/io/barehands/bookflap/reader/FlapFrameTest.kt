package io.barehands.bookflap.reader

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FlapFrameTest {
    @Test
    fun openingKeepsClosedImageAndRevealsAnswerOnSchedule() {
        val start = flapFrame(FlapPhase.Opening, elapsedMs = 0, durationMs = 800)
        val beforeAnswer = flapFrame(FlapPhase.Opening, elapsedMs = 449, durationMs = 800)
        val answerStarts = flapFrame(FlapPhase.Opening, elapsedMs = 450, durationMs = 800)
        val finished = flapFrame(FlapPhase.Opening, elapsedMs = 800, durationMs = 800)

        assertEquals(1f, start.closedOpacity, 0f)
        assertEquals(0f, beforeAnswer.answerOpacity, 0f)
        assertEquals(0f, answerStarts.answerOpacity, 0f)
        assertEquals(1f, finished.answerOpacity, 0f)
        assertEquals(0f, finished.foldOpacity, 0f)
        assertEquals(-112f, finished.rotationDegrees, 0f)
    }

    @Test
    fun foldOpacityFadesOnlyAfterTheFirstTwelvePercent() {
        val beforeFold = flapFrame(FlapPhase.Opening, elapsedMs = 80, durationMs = 800)
        val midpoint = flapFrame(FlapPhase.Opening, elapsedMs = 600, durationMs = 800)

        assertEquals(0f, beforeFold.rotationDegrees, 0f)
        assertEquals(1f, beforeFold.foldOpacity, 0f)
        assertTrue(midpoint.foldOpacity < 1f)
        assertTrue(midpoint.foldOpacity > 0f)
    }

    @Test
    fun closingHidesAnswerAndRestoresClosedPanel() {
        val halfway = flapFrame(FlapPhase.Closing, elapsedMs = 225, durationMs = 800)
        val finished = flapFrame(FlapPhase.Closing, elapsedMs = 450, durationMs = 800)

        assertEquals(0f, halfway.answerOpacity, 0f)
        assertEquals(0f, halfway.foldOpacity, 0f)
        assertTrue(halfway.closedOpacity > 0f && halfway.closedOpacity < 1f)
        assertEquals(1f, finished.closedOpacity, 0f)
    }
}
