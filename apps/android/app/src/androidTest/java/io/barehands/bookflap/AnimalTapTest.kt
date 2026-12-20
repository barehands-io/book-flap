package io.barehands.bookflap

import android.content.pm.ActivityInfo
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.performClick
import org.junit.Rule
import org.junit.Test

class AnimalTapTest {
    @get:Rule val reader = createAndroidComposeRule<MainActivity>()

    @Test
    fun pigTapLeavesAnswerOpen() {
        reader.activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        fun waitFor(label: String) = reader.waitUntil(5000) {
            reader.onAllNodesWithContentDescription(label).fetchSemanticsNodes().isNotEmpty()
        }
        val pig = reader.onNodeWithContentDescription("Oink! Oink!")
        waitFor("Lift the flap!")
        pig.assertDoesNotExist()
        reader.onNodeWithContentDescription("Lift the flap!").performClick()
        waitFor("Oink! Oink!")
        pig.performClick()
        pig.assertIsDisplayed()
        reader.onNodeWithContentDescription("Close the flap").performClick()
        pig.assertDoesNotExist()
    }
}
