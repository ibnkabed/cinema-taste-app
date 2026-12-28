package com.ibnkabed.cinemataste

import android.content.Context
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import org.json.JSONArray
import java.time.LocalDate
import java.util.Locale

/** English or Arabic, following the phone's language. */
object Lang { var arabic by mutableStateOf(false) }

fun tr(en: String, ar: String) = if (Lang.arabic) ar else en
fun oneDigit(v: Double): String = String.format(Locale.US, "%.1f", v)

fun counted(n: Int, one: String, many: String, ar1: String, ar2: String, arFew: String, arMany: String) = when {
    !Lang.arabic -> "$n ${if (n == 1) one else many}"
    n == 1 -> ar1
    n == 2 -> ar2
    n in 3..10 -> "$n $arFew"
    else -> "$n $arMany"
}

private val arabicGenres = mapOf("Drama" to "دراما", "Thriller" to "إثارة", "Crime" to "جريمة", "Mystery" to "غموض", "Sci-Fi" to "خيال علمي", "Fantasy" to "فانتازيا",
    "Comedy" to "كوميديا", "Action" to "أكشن", "Romance" to "رومانسي", "Horror" to "رعب", "History" to "تاريخي", "War" to "حربي",
    "Documentary" to "وثائقي", "Animation" to "رسوم متحركة", "Family" to "عائلي", "Biography" to "سيرة")

fun genreLabel(g: String) = if (Lang.arabic) arabicGenres[g] ?: g else g
fun genreList(g: List<String>) = g.take(3).joinToString(tr(", ", "، ")) { genreLabel(it) }

/** The sign and colour a genre gives a title that has no poster. */
fun genreSign(g: String?): Pair<ImageVector, Color> = when (g) {
    "Drama" -> Icons.Filled.TheaterComedy to Color(0xFF6B4A7E); "Thriller" -> Icons.Filled.Bolt to Color(0xFF7A4A2C); "Crime" -> Icons.Filled.Lock to Color(0xFF4A5568)
    "Mystery" -> Icons.Filled.Search to Color(0xFF3F4C8A); "Sci-Fi" -> Icons.Filled.RocketLaunch to Color(0xFF23607E); "Fantasy" -> Icons.Filled.AutoFixHigh to Color(0xFF5A4AA0)
    "Comedy" -> Icons.Filled.SentimentVerySatisfied to Color(0xFF8A6414); "Action" -> Icons.Filled.LocalFireDepartment to Color(0xFF94442A); "Romance" -> Icons.Filled.Favorite to Color(0xFF93405E)
    "Horror" -> Icons.Filled.DarkMode to Color(0xFF3A3350); "History" -> Icons.Filled.AccountBalance to Color(0xFF6E5A36); "War" -> Icons.Filled.Flag to Color(0xFF55603A)
    "Documentary" -> Icons.Filled.Public to Color(0xFF2B6A5B); "Animation" -> Icons.Filled.Palette to Color(0xFF2F6D93); "Family" -> Icons.Filled.FamilyRestroom to Color(0xFF3E7A4C)
    "Biography" -> Icons.Filled.Badge to Color(0xFF5C5270); else -> Icons.Filled.Movie to Color(0xFF44506B)
}

fun lensLabel(l: Lens) = when (l) {
    Lens.STORY -> tr("Story", "القصة"); Lens.CHARACTERS -> tr("Characters", "الشخصيات"); Lens.PACE -> tr("Pace", "الإيقاع")
    Lens.ATMOSPHERE -> tr("Atmosphere", "الأجواء"); Lens.ENDING -> tr("Ending", "النهاية")
}

fun shelfName(s: Shelf) = when (s) {
    Shelf.QUEUE -> tr("To watch", "للمشاهدة"); Shelf.WATCHLIST -> tr("Considering", "قيد النظر")
    Shelf.WATCHED -> tr("Watched", "شاهدته"); Shelf.ARCHIVE -> tr("Archive", "الأرشيف")
}

fun metaLine(t: Title) = listOfNotNull(if (t.series) tr("Series", "مسلسل") else tr("Film", "فيلم"), t.year?.toString(),
    genreList(t.genres).ifEmpty { null }, t.score?.let { "TMDb ${oneDigit(it)}" }).joinToString(" · ")

/** Films and series to start from, kept in the app (`shared/picks.json`), so Discover has content with no key. */
object Picks {
    private var raw = JSONArray()
    fun load(context: Context) { raw = JSONArray(context.assets.open("picks.json").bufferedReader().readText()) }
    fun all(): List<Title> = (0 until raw.length()).map { i ->
        val o = raw.getJSONObject(i); val g = o.getJSONArray("genres")
        Title(id = o.getString("id"), name = tr(o.getString("en"), o.getString("ar")), year = o.getInt("year"), series = o.getBoolean("series"), seasons = o.getInt("seasons"),
            genres = (0 until g.length()).map { g.getString(it) }, synopsis = tr(o.getString("about_en"), o.getString("about_ar")))
    }
}

/** Why a title got its number: each of its genres that the user has rated, 1..5. */
data class Reason(val genre: String, val stars: Double, val count: Int) {
    val helps get() = stars >= 3
    val text get() = tr("$genre: you give it ${oneDigit(stars)} of 5 on average, from ${counted(count, "title", "titles", "", "", "", "")}",
        "${genreLabel(genre)}: متوسط تقييمك ${oneDigit(stars)} من 5، من ${counted(count, "", "", "عمل واحد", "عملين", "أعمال", "عملًا")}")
}

fun reasons(t: Title, p: Profile) = t.genres.mapNotNull { g -> p.genre[g]?.let { Reason(g, 3 + 2 * it, p.genreCount[g] ?: 0) } }.sortedByDescending { it.stars }

enum class Tab { HOME, LISTS, DISCOVER, WATCHED, MORE }
enum class Page { TASTE, SETTINGS, ABOUT }

/** Where the app stands, and the line shown after an action, with its undo. */
class Way(private val store: Store) {
    class Said(val text: String, val undo: () -> Unit)

    var tab by mutableStateOf(Tab.HOME)
    var list by mutableStateOf(Shelf.QUEUE)
    var title by mutableStateOf<Title?>(null)
    var page by mutableStateOf<Page?>(null)
    var editing by mutableStateOf<Title?>(null)
    var said by mutableStateOf<Said?>(null)

    val deep get() = title != null || page != null
    fun go(t: Tab) { tab = t; title = null; page = null }
    fun back() { if (title != null) title = null else page = null }

    /** Moves a title to a shelf, adding it to the journal when it is new there. */
    fun move(t: Title, shelf: Shelf) {
        val before = store.title(t.id)
        store.upsert(t.copy(shelf = shelf, added = LocalDate.now()))
        said = Said(when (shelf) {
            Shelf.QUEUE -> tr("Added to «To watch»", "أُضيف إلى «للمشاهدة»"); Shelf.WATCHLIST -> tr("Added to «Considering»", "أُضيف إلى «قيد النظر»")
            Shelf.WATCHED -> tr("Moved to «Watched»", "نُقل إلى «شاهدته»"); Shelf.ARCHIVE -> tr("Moved to the archive", "نُقل إلى الأرشيف")
        }) { store.restore(t.id, before) }
    }

    fun delete(t: Title) { store.remove(t); title = null; said = Said(tr("Deleted", "حُذف")) { store.restore(t.id, t) } }
}
