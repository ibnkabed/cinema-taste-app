package com.ibnkabed.cinemataste

import android.app.LocaleManager
import android.graphics.Bitmap
import android.os.LocaleList
import android.view.accessibility.AccessibilityNodeInfo
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.FixMethodOrder
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.MethodSorters
import java.io.File

/**
 * Walks every screen of the app in the emulator and uses each feature, in both languages and both looks, keeping a
 * screenshot of each step in the app's files folder (`.github/workflows/android.yml` pulls them). The tests run in name order.
 */
@RunWith(AndroidJUnit4::class)
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
class AppUiTest {
    @get:Rule val rule = createEmptyComposeRule()
    private lateinit var scenario: ActivityScenario<MainActivity>

    @Before fun open() { scenario = ActivityScenario.launch(MainActivity::class.java) }
    @After fun close() = scenario.close()

    /** On a busy machine the emulator's home screen may stop answering, and Android puts its window over the app. */
    private fun putAwaySystemErrors() {
        val automation = InstrumentationRegistry.getInstrumentation().uiAutomation
        val end = System.currentTimeMillis() + 10_000
        while (System.currentTimeMillis() < end) {
            val button = automation.rootInActiveWindow?.let { root -> listOf("android:id/aerr_wait", "android:id/aerr_close").firstNotNullOfOrNull { root.findAccessibilityNodeInfosByViewId(it).firstOrNull() } } ?: return
            button.performAction(AccessibilityNodeInfo.ACTION_CLICK)
            Thread.sleep(500)
        }
        throw AssertionError("An Android error window stays over the app")
    }

    /** Clicks what has this tag or description. */
    private fun press(name: String) {
        putAwaySystemErrors()
        val m = hasTestTag(name) or (hasContentDescription(name) and hasClickAction())
        rule.waitUntil(30_000) { rule.onAllNodes(m).fetchSemanticsNodes().isNotEmpty() }
        val node = rule.onAllNodes(m).onFirst()
        runCatching { node.performScrollTo() }
        node.performClick()
        rule.waitForIdle()
    }

    private fun shot(name: String) {
        putAwaySystemErrors()
        rule.waitForIdle()
        Thread.sleep(600)
        val inst = InstrumentationRegistry.getInstrumentation()
        val bmp = inst.uiAutomation.takeScreenshot() ?: return
        val dir = File(inst.targetContext.getExternalFilesDir(null), "uitest").apply { mkdirs() }
        File(dir, "$name.png").outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    /** Clicks the first clickable element showing exactly this text (a tab, a button, a list card). */
    private fun tap(text: String) {
        putAwaySystemErrors()
        rule.waitUntil(30_000) { rule.onAllNodes(hasText(text) and hasClickAction()).fetchSemanticsNodes().isNotEmpty() }
        val node = rule.onAllNodes(hasText(text) and hasClickAction()).onFirst()
        // The keyboard shrinks a form after typing, so a Save button below the fields can leave the screen:
        // bring it into view first (tabs have no scroll parent, hence runCatching).
        // The keyboard may still be sliding in, which moves the button under the click, so wait until it stands still.
        var last: Rect? = null
        for (i in 1..15) {
            runCatching { node.performScrollTo() }
            rule.waitForIdle()
            val now = node.fetchSemanticsNode().boundsInRoot
            if (now == last) break
            last = now
            Thread.sleep(400)
        }
        node.performClick()
        rule.waitForIdle()
    }

    private fun field(label: String, value: String) =
        rule.onAllNodes(hasSetTextAction() and hasText(label, substring = true)).onFirst().performTextInput(value)

    private fun waitFor(text: String) = rule.waitUntil(30_000) {
        rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()
    }

    private fun language(tag: String) {
        val ctx = InstrumentationRegistry.getInstrumentation().targetContext
        ctx.getSystemService(LocaleManager::class.java).applicationLocales = LocaleList.forLanguageTags(tag)
        Thread.sleep(1500)
        scenario.recreate()
        rule.waitForIdle()
    }

    private fun dark(yes: Boolean) {
        InstrumentationRegistry.getInstrumentation().uiAutomation.executeShellCommand("cmd uimode night ${if (yes) "yes" else "no"}").close()
        Thread.sleep(1500)
        rule.waitForIdle()
    }

    /** A row is one element whose text starts with the title's name. */
    private fun open(name: String) = tapPart(name)

    private fun tapPart(text: String) {
        putAwaySystemErrors()
        val m = hasText(text, substring = true) and hasClickAction() and !hasSetTextAction()
        rule.waitUntil(30_000) { rule.onAllNodes(m).fetchSemanticsNodes().isNotEmpty() }
        val node = rule.onAllNodes(m).onFirst()
        runCatching { node.performScrollTo() }
        node.performClick()
        rule.waitForIdle()
    }

    private fun gone(text: String) = rule.waitUntil(30_000) { rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isEmpty() }

    /** A journal made of the app's own list, for the pages that need one. */
    private val sample = "pick-spirited-away:WATCHED:5," +
        "pick-the-lives-of-others:WATCHED:5," +
        "pick-chernobyl:WATCHED:5," +
        "pick-12-angry-men:WATCHED:4," +
        "pick-sherlock:WATCHED:4," +
        "pick-the-office:WATCHED:3," +
        "pick-get-out:WATCHED:2," +
        "pick-alien:WATCHED:2," +
        "pick-arrival:QUEUE:0," +
        "pick-the-pianist:QUEUE:0," +
        "pick-dark:QUEUE:0," +
        "pick-coco:QUEUE:0," +
        "pick-theeb:WATCHLIST:0," +
        "pick-memento:WATCHLIST:0," +
        "pick-mad-max-fury-road:ARCHIVE:0"

    private fun fill() {
        val ctx = InstrumentationRegistry.getInstrumentation().targetContext
        val store = Store(ctx).apply { clear() }
        val picks = Picks.all().associateBy { it.id }
        sample.split(",").map { it.split(":") }.forEach { (id, shelf, rating) ->
            val t = picks.getValue(id); val stars = rating.toInt(); val watched = shelf == "WATCHED"
            store.add(t.copy(shelf = Shelf.valueOf(shelf), rating = stars, seasonsWatched = if (watched && t.series) maxOf(t.seasons - 1, 1) else 0,
                lenses = if (stars == 5) mapOf(Lens.STORY to 5, Lens.ATMOSPHERE to 5, Lens.PACE to 3) else emptyMap()))
        }
        scenario.recreate()
        rule.waitForIdle()
    }

    @Test fun test1_English() {
        dark(false); language("en")
        waitFor("Start with what you've seen"); shot("en-01-tonight-empty")
        press("tab-LISTS"); shot("en-02-lists-empty")

        // Discover works with no key: the app's own list, by kind and by genre, and a search in it
        press("tab-DISCOVER"); waitFor("The Shawshank Redemption"); shot("en-03-discover")
        press("kind-series"); gone("The Shawshank Redemption"); waitFor("Breaking Bad"); press("kind-all")
        press("genre-Horror"); gone("Breaking Bad"); waitFor("Alien"); press("genre-Horror")
        rule.onAllNodes(hasTestTag("search")).onFirst().performScrollTo().performTextInput("Arriv")
        waitFor("Arrival"); shot("en-04-discover-search")
        open("Arrival"); waitFor("Rate a title that shares a genre"); shot("en-05-title-new")
        tap("I want to watch it"); waitFor("Undo"); shot("en-06-added")
        tap("Undo"); waitFor("Consider it")
        tap("I want to watch it"); waitFor("Not sure yet")

        // Cancel leaves the title where it was; Save works once stars are chosen
        tap("I watched it"); waitFor("What mattered (optional)")
        rule.onAllNodes(hasText("Save")).onFirst().assertIsNotEnabled()
        tap("Cancel"); waitFor("Not sure yet")
        tap("I watched it"); press("star-5"); shot("en-07-rate"); tap("Save"); waitFor("Change my rating")
        pressBack()

        // The number appears on another title of the same genre, with its reason
        open("Interstellar"); waitFor("Sci-Fi: you give it 5.0 of 5 on average, from 1 title"); shot("en-08-title-reasons")
        tap("Consider it"); pressBack()

        // By hand
        press("tab-LISTS"); press("Add a title")
        field("Title", "The Room"); field("Year", "2003"); press("pick-Drama"); shot("en-09-add-by-hand"); tap("Save")
        waitFor("The Room"); tap("Considering 1"); waitFor("Interstellar")
        press("tab-WATCHED"); waitFor("Arrival")

        press("tab-MORE"); shot("en-10-more")
        waitFor("Report a problem or ask a question"); assertTrue(Support.url, Support.url.startsWith("https://ibnkabed-support.pages.dev/?app=cinema-taste&v=${BuildConfig.VERSION_NAME}&os=android&lang=en"))
        tapPart("TMDb and my library"); waitFor("A free API key"); shot("en-11-settings"); pressBack()
        tapPart("About and data"); waitFor("Copyright (c) 2026 IbnKabed"); shot("en-12-about"); pressBack()
    }

    /** The backup holds the titles and not the keys, comes back whole, and a wrong file changes nothing. */
    @Test fun test1b_Backup() {
        val store = Store(InstrumentationRegistry.getInstrumentation().targetContext)
        val before = store.titles.toList()
        assertTrue(before.isNotEmpty())
        store.setSettings(Settings(tmdbKey = "my-key"))
        val file = store.exportJson()
        assertFalse(file.contains("my-key"))
        assertTrue(runCatching { store.importJson("not a journal") }.isFailure)
        assertEquals(before, store.titles.toList())
        store.clear(); store.importJson(file)
        assertEquals(before, store.titles.toList())
        assertEquals("my-key", store.settings.value.tmdbKey)
        store.setSettings(Settings())
    }

    /** Every page with a filled journal. */
    private fun walk(lang: String, night: Boolean) {
        val ar = lang == "ar"; val name = "$lang-" + if (night) "dark" else "light"
        dark(night); language(lang); fill()
        waitFor(if (ar) "الأول في قائمتك" else "First on your list"); shot("$name-1-tonight")
        rule.onAllNodes(hasText(if (ar) "أحببته" else "You loved")).onFirst().performScrollTo(); shot("$name-2-tonight-more")
        press("tab-LISTS"); shot("$name-3-lists")
        open(if (ar) "عازف البيانو" else "The Pianist"); waitFor(if (ar) "كم يناسبك" else "How it fits you"); shot("$name-4-title"); pressBack()
        press("tab-DISCOVER"); shot("$name-5-discover")
        press("tab-WATCHED"); shot("$name-6-watched")
        open(if (ar) "المخطوفة" else "Spirited Away"); shot("$name-7-watched-title"); pressBack()
        press("tab-MORE"); tapPart(if (ar) "ذائقتي" else "My taste"); waitFor(if (ar) "ما يهمّك" else "What matters to you"); shot("$name-8-taste"); pressBack()
    }

    @Test fun test2_ArabicLight() {
        walk("ar", false)
        tapPart("TMDb ومكتبتي"); shot("ar-light-9-settings"); pressBack()
        tapPart("عن التطبيق والبيانات"); shot("ar-light-10-about"); pressBack()
        press("tab-WATCHED"); press("شاهدت…"); shot("ar-light-11-rate"); tap("إلغاء")
    }

    @Test fun test3_EnglishLight() = walk("en", false)
    @Test fun test4_ArabicDark() = walk("ar", true)
    @Test fun test5_EnglishDark() = walk("en", true)

    @Test fun test6_DeleteAll() {
        dark(false); language("en"); fill()
        press("tab-MORE"); tapPart("About and data"); tap("Delete all titles"); shot("en-13-delete"); tap("Delete")
        press("tab-WATCHED"); waitFor("Rate what you have watched"); shot("en-14-after-delete")
    }

    private fun pressBack() {
        scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        rule.waitForIdle()
    }
}
