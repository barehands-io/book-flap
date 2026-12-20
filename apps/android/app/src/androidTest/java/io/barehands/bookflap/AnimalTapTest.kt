package io.barehands.bookflap

import android.content.pm.ActivityInfo
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.click
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import org.junit.Rule
import org.junit.Test

class AnimalTapTest {
    @get:Rule val reader = createAndroidComposeRule<MainActivity>()

    private fun waitFor(label: String) = reader.waitUntil(5000) {
        reader.onAllNodesWithContentDescription(label).fetchSemanticsNodes().isNotEmpty()
    }

    private fun tap(label: String) = reader.onNodeWithContentDescription(label).performClick()

    @Test
    fun readTextSettlesRevealAndNeverDisclosesClosedAnswer() {
        reader.activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        waitFor("Lift the flap!")
        tap("Book options")
        reader.onNodeWithText("Read text").performClick()
        reader.onNodeWithText("It's a pig!").assertDoesNotExist()
        reader.onNodeWithText("Done").performClick()
        tap("Lift the flap!")
        tap("Book options")
        reader.onNodeWithText("Read text").performClick()
        reader.onNodeWithText("Done").performClick()
        reader.onNodeWithText("It's a pig!").assertIsDisplayed()
        reader.onNodeWithContentDescription("Read to me").assertIsDisplayed()
        tap("Book options")
        reader.onNodeWithText("Again").performClick()
        reader.onNodeWithText("It's a pig!").assertDoesNotExist()
    }

    @Test
    fun pigTapLeavesAnswerOpen() {
        reader.activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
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

    @Test
    fun wholeBookSilentRevealAndLocalizedRestart() {
        reader.activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        waitFor("Lift the flap!")
        tap("Book options")
        reader.onNodeWithText("Automatic narration").assertIsOn().performClick()
        reader.activityRule.scenario.recreate()
        reader.activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        waitFor("Lift the flap!")
        for (sound in listOf("Oink! Oink!", "Maa! Maa!", "Quack! Quack!", "Meow! Meow!")) {
            tap("Lift the flap!")
            waitFor(sound)
            reader.onNodeWithContentDescription("Read to me").assertIsDisplayed()
            tap(sound)
            tap("Next")
            reader.onNodeWithContentDescription(sound).assertDoesNotExist()
        }
        tap("Back")
        reader.onNodeWithText("Is she behind the basket?").assertIsDisplayed()
        tap("Next")
        reader.onNodeWithText("The End.").assertDoesNotExist()
        tap("Next")
        waitFor("Cluck! Cluck!")
        reader.onNodeWithText("The End.").assertIsDisplayed()
        val chicks = reader.onAllNodesWithContentDescription("Cheep! Cheep! Cheep!")
        repeat(3) { chicks[it].performTouchInput { click() } }
        tap("Book options")
        reader.onNodeWithText("Igbo").performClick()
        reader.onNodeWithText("Kokorokoo…").assertIsDisplayed()
        reader.onNodeWithText("Ọgwụgwụ.").assertDoesNotExist()
        tap("Welie mkpuchi ahụ!")
        waitFor("Kokorokoo! Kokorokoo!")
        tap("Kokorokoo! Kokorokoo!")
        reader.onNodeWithText("Ọgwụgwụ.").assertIsDisplayed()
        tap("Gụọ ya ọzọ")
        reader.onNodeWithText("Ọ nọ n’ime ọhịa ahụ?").assertIsDisplayed()
        tap("Book options")
        reader.onNodeWithText("English").performClick()
        tap("Book options")
        reader.onNodeWithText("Automatic narration").assertIsOff().performClick()
    }
}
