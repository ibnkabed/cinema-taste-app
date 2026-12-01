package com.ibnkabed.cinemataste

import android.app.LocaleManager
import android.graphics.Bitmap
import android.os.LocaleList
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.FixMethodOrder
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.MethodSorters
import java.io.File

/**
 * Walks every screen of the app in the emulator and uses each feature that needs no key (TMDb and Jellyfin need the
 * user's own): adding to the watchlist, rating watched titles, the title page, taste, settings and about, in English
 * and then in Arabic, keeping a screenshot of each step (`.github/workflows/android.yml` pulls them).
 */
@RunWith(AndroidJUnit4::class)
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
class AppUiTest {
    @get:Rule val rule = createAndroidComposeRule<MainActivity>()

    private fun shot(name: String) {
        rule.waitForIdle()
        Thread.sleep(600)
        val inst = InstrumentationRegistry.getInstrumentation()
        val bmp = inst.uiAutomation.takeScreenshot() ?: return
        val dir = File(inst.targetContext.getExternalFilesDir(null), "uitest").apply { mkdirs() }
        File(dir, "$name.png").outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    /** Clicks the first clickable element showing this text (a tab, a button, a chip, a row). */
    private fun tap(text: String, substring: Boolean = false) {
        val m = hasText(text, substring = substring) and hasClickAction()
        rule.waitUntil(10_000) { rule.onAllNodes(m).fetchSemanticsNodes().isNotEmpty() }
        rule.onAllNodes(m).onFirst().performClick()
        rule.waitForIdle()
    }

    private fun field(label: String, value: String) =
        rule.onAllNodes(hasSetTextAction() and hasText(label, substring = true)).onFirst().performTextInput(value)

    private fun waitFor(text: String) = rule.waitUntil(10_000) {
        rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()
    }

    private fun add() {
        rule.onAllNodes(hasContentDescription("Add") and hasClickAction()).onFirst().performClick()
        rule.waitForIdle()
    }

    private fun language(tag: String) {
        val ctx = InstrumentationRegistry.getInstrumentation().targetContext
        ctx.getSystemService(LocaleManager::class.java).applicationLocales = LocaleList.forLanguageTags(tag)
        Thread.sleep(1500)
        rule.activityRule.scenario.recreate()
        rule.waitForIdle()
    }

    private fun pressBack() {
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        rule.waitForIdle()
    }

    @Test fun test1_English() {
        language("en")
        waitFor("Tonight"); shot("en-01-home-empty")

        tap("My lists"); shot("en-02-lists-empty")
        add()
        field("Title", "Inception"); field("Year", "2010"); tap("Sci-Fi")
        shot("en-03-add-watchlist"); tap("Save")
        tap("Watchlist", substring = true)
        waitFor("Inception"); shot("en-04-lists-one")
        tap("Inception", substring = true); shot("en-05-title-detail"); pressBack()

        tap("Watched"); shot("en-06-watched-empty")
        for ((name, stars, genre) in listOf(Triple("Spirited Away", 5, "Animation"), Triple("The Room", 1, "Drama"))) {
            add()
            field("Title", name)
            rule.onAllNodesWithTag("star-$stars").onFirst().performClick()
            tap(genre)
            if (stars == 5) shot("en-07-rate-title")
            tap("Save")
            waitFor(name)
        }
        shot("en-08-watched-two")
        tap("Spirited Away", substring = true); shot("en-09-watched-detail"); pressBack()

        tap("Home"); waitFor("Spirited Away"); shot("en-10-home-filled")
        tap("Discover"); waitFor("TMDb API key"); shot("en-11-discover-no-key")
        tap("More"); shot("en-12-more")
        tap("My taste"); shot("en-13-taste"); pressBack()
        tap("Settings: TMDb and Jellyfin library"); shot("en-14-settings"); pressBack()
        tap("About and data"); waitFor("Source code on GitHub"); shot("en-15-about"); pressBack()
    }

    @Test fun test2_Arabic() {
        language("ar")
        waitFor("الليلة"); shot("ar-01-home")
        tap("قوائمي"); shot("ar-02-lists")
        tap("اكتشف"); shot("ar-03-discover")
        tap("شاهدته"); waitFor("Spirited Away"); shot("ar-04-watched")
        tap("المزيد"); shot("ar-05-more")
        tap("ذائقتي"); shot("ar-06-taste"); pressBack()
        tap("الإعدادات: TMDb ومكتبة Jellyfin"); shot("ar-07-settings"); pressBack()
        tap("عن التطبيق والبيانات"); shot("ar-08-about")
        language("en")
    }
}
