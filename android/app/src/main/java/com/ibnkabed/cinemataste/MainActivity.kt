package com.ibnkabed.cinemataste

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        Lang.arabic = resources.configuration.locales[0].language == "ar"
        Picks.load(this)
        val store = Store(this)
        setContent { CinemaTheme { App(store) } }
    }
}

@Composable
fun App(store: Store) {
    val way = remember { Way(store) }
    BackHandler(way.deep || way.tab != Tab.HOME) { if (way.deep) way.back() else way.go(Tab.HOME) }
    Scaffold(containerColor = look.page, bottomBar = {
        Column {
            HorizontalDivider(color = look.line)
            NavigationBar(containerColor = look.card, tonalElevation = 0.dp) {
                listOf(
                    Triple(Tab.HOME, Icons.Filled.LocalMovies, tr("Tonight", "الليلة")), Triple(Tab.LISTS, Icons.Filled.Bookmark, tr("My lists", "قوائمي")),
                    Triple(Tab.DISCOVER, Icons.Filled.TravelExplore, tr("Discover", "اكتشف")), Triple(Tab.WATCHED, Icons.Filled.Star, tr("Watched", "شاهدته")),
                    Triple(Tab.MORE, Icons.Filled.MoreHoriz, tr("More", "المزيد")),
                ).forEach { (t, icon, label) ->
                    NavigationBarItem(way.tab == t, { way.go(t) }, { Icon(icon, null) }, Modifier.testTag("tab-${t.name}"), label = { Text(label, maxLines = 1, fontSize = 12.sp) },
                        colors = NavigationBarItemDefaults.colors(look.gold, look.gold, look.inner, look.dim, look.dim))
                }
            }
        }
    }) { pad ->
        Box(Modifier.padding(pad).fillMaxSize()) {
            val open = way.title
            when {
                open != null -> key(open.id) { TitlePage(open, store, way) }
                way.page == Page.TASTE -> TastePage(store, way)
                way.page == Page.SETTINGS -> SettingsPage(store, way)
                way.page == Page.ABOUT -> AboutPage(store, way)
                way.tab == Tab.HOME -> TonightPage(store, way)
                way.tab == Tab.LISTS -> ListsPage(store, way)
                way.tab == Tab.DISCOVER -> DiscoverPage(store, way)
                way.tab == Tab.WATCHED -> WatchedPage(store, way)
                else -> MorePage(way)
            }
            way.said?.let { said ->
                LaunchedEffect(said) { delay(6000); if (way.said == said) way.said = null }
                Row(Modifier.align(Alignment.BottomCenter).padding(16.dp).fillMaxWidth().background(look.ink, RoundedCornerShape(14.dp)).padding(start = 16.dp, end = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(said.text, Modifier.weight(1f), color = look.page, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    TextButton({ said.undo(); way.said = null }) { Text(tr("Undo", "تراجع"), color = if (look.page.red > 0.5f) Gold else look.page, fontWeight = FontWeight.Bold) }
                }
            }
        }
    }
    way.editing?.let { t -> TitleEditor(t, store) { way.editing = null } }
}

/** A page: its title, an action beside it, and what scrolls under them. */
@Composable
fun PageOf(title: String, back: (() -> Unit)? = null, action: @Composable () -> Unit = {}, content: @Composable ColumnScope.() -> Unit) = Column(Modifier.fillMaxSize()) {
    Row(Modifier.fillMaxWidth().background(look.page).heightIn(min = 60.dp).padding(start = if (back == null) 18.dp else 4.dp, end = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        if (back != null) IconButton(back) { Icon(Icons.AutoMirrored.Filled.ArrowBack, tr("Back", "رجوع")) }
        Text(title, Modifier.weight(1f), fontSize = if (back == null) 26.sp else 20.sp, fontWeight = FontWeight.Bold, maxLines = 1)
        action()
    }
    Column(Modifier.fillMaxSize().imePadding().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp).padding(bottom = 24.dp), Arrangement.spacedBy(10.dp), content = content)
}

@Composable
fun AddButton(name: String, click: () -> Unit) = FilledIconButton(click, colors = IconButtonDefaults.filledIconButtonColors(Gold, OnGold)) { Icon(Icons.Filled.Add, name) }

@Composable
private fun TitleRows(list: List<Title>, store: Store, p: Profile, way: Way, showsScore: Boolean = true) =
    Column { list.forEach { t -> val mine = store.known(t) ?: t; key(t.id) { TitleRow(mine, store.shownScore(mine, p), showsScore) { way.title = mine } } } }

// ---- Tonight

@Composable
fun TonightPage(store: Store, way: Way) = PageOf(tr("Tonight", "الليلة")) {
    val p = store.profile()
    val queue = store.ranked(store.shelf(Shelf.QUEUE), p)
    val candidates = store.ranked(store.shelf(Shelf.WATCHLIST), p)
    val next = queue + candidates
    val seasons = store.titles.filter { it.newSeason }
    if (store.titles.isEmpty()) EmptyCard(Icons.Filled.Star, tr("Start with what you've seen", "ابدأ بما شاهدته"),
        tr("Rate a few films or series, and the app shows what fits you and why.", "قيّم بضعة أفلام أو مسلسلات، فيعرض لك التطبيق ما يناسبك ولماذا."), tr("Rate titles", "قيّم أعمالًا")) { way.go(Tab.DISCOVER) }
    next.firstOrNull()?.let { t ->
        Panel(click = { way.title = t }) {
            Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                Poster(t, 112.dp)
                Column(Modifier.weight(1f), Arrangement.spacedBy(5.dp)) {
                    Text(if (queue.isNotEmpty()) tr("First on your list", "الأول في قائمتك") else tr("Best of what you're considering", "أفضل ما تنظر فيه"), color = look.gold, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                    Text(t.name, fontSize = 20.sp, fontWeight = FontWeight.Bold, maxLines = 3)
                    Small(metaLine(t))
                    if (t.synopsis.isNotEmpty()) Text(t.synopsis, fontSize = 13.sp, lineHeight = 19.sp, maxLines = 3)
                    store.shownScore(t, p)?.let { s ->
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            Text("$s", color = scoreColor(s), fontSize = 28.sp, fontWeight = FontWeight.ExtraBold); Small(tr("of 100, fits you", "من 100، يناسبك"))
                        }
                    }
                }
            }
        }
    }
    if (store.titles.isNotEmpty()) Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf(Triple(tr("To watch", "للمشاهدة"), queue.size) { way.list = Shelf.QUEUE; way.go(Tab.LISTS) }, Triple(tr("Considering", "قيد النظر"), candidates.size) { way.list = Shelf.WATCHLIST; way.go(Tab.LISTS) },
            Triple(tr("Watched", "شاهدته"), store.shelf(Shelf.WATCHED).size) { way.go(Tab.WATCHED) }).forEach { (label, n, open) ->
            Panel(Modifier.weight(1f), 10.dp, open) {
                Text("$n", Modifier.fillMaxWidth(), fontSize = 22.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
                Text(label, Modifier.fillMaxWidth(), color = look.dim, fontSize = 13.sp, textAlign = TextAlign.Center, maxLines = 1)
            }
        }
    }
    if (next.size > 1) {
        Heading(tr("After it", "وبعده"), action = tr("All my lists", "كل قوائمي")) { way.go(Tab.LISTS) }
        TitleRows(next.drop(1).take(4), store, p, way)
    }
    if (seasons.isNotEmpty()) { Heading(tr("New seasons you haven't watched", "مواسم جديدة لم تشاهدها")); TitleRows(seasons, store, p, way, false) }
    if (next.isEmpty()) {
        Heading(if (p.rated == 0) tr("Have you seen any of these?", "هل شاهدت شيئًا من هذه؟") else tr("Fits you, from the app's list", "يناسبك، من قائمة التطبيق"), action = tr("More of them", "المزيد منها")) { way.go(Tab.DISCOVER) }
        TitleRows(store.ranked(Picks.all().filter { store.known(it) == null }, p).take(4), store, p, way)
    }
    if (p.loved.isNotEmpty()) {
        Heading(tr("You loved", "أحببته"), action = tr("All", "الكل")) { way.go(Tab.WATCHED) }
        Row(Modifier.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(10.dp)) {
            p.loved.take(8).forEach { t ->
                Column(Modifier.clickable(role = Role.Button) { way.title = t }.semantics { contentDescription = t.name }, Arrangement.spacedBy(5.dp)) { Poster(t, 96.dp); Stars(t.rating, 13) }
            }
        }
    }
}

// ---- Lists

enum class Kind { ALL, FILMS, SERIES; fun has(t: Title) = this == ALL || (this == SERIES) == t.series }

@Composable
fun KindChips(kind: Kind, choose: (Kind) -> Unit) {
    Choice(tr("All", "الكل"), kind == Kind.ALL, "kind-all") { choose(Kind.ALL) }
    Choice(tr("Films", "أفلام"), kind == Kind.FILMS, "kind-films") { choose(Kind.FILMS) }
    Choice(tr("Series", "مسلسلات"), kind == Kind.SERIES, "kind-series") { choose(Kind.SERIES) }
}

@Composable
fun ListsPage(store: Store, way: Way) = PageOf(tr("My lists", "قوائمي"), action = { AddButton(tr("Add a title", "إضافة عمل")) { way.editing = Title(name = "", shelf = way.list) } }) {
    var kind by remember { mutableStateOf(Kind.ALL) }
    val p = store.profile()
    val all = store.shelf(way.list)
    Segments(listOf(Shelf.QUEUE, Shelf.WATCHLIST).map { it to "${shelfName(it)} ${store.shelf(it).size}" }, way.list) { way.list = it }
    Small(if (way.list == Shelf.QUEUE) tr("What you decided to watch, best fit first.", "ما قررت مشاهدته، والأنسب لك أولًا.")
        else tr("What you're not sure about yet: see how it fits, then decide.", "ما لم تقرره بعد: انظر كم يناسبك ثم قرر."))
    if (all.isEmpty()) EmptyCard(Icons.Filled.Bookmark, tr("Nothing here yet", "لا شيء هنا بعد"), tr("Pick from Discover, or add a title by hand with +.", "اختر من «اكتشف»، أو أضف عملًا بنفسك من +."),
        tr("Open Discover", "افتح «اكتشف»")) { way.go(Tab.DISCOVER) }
    else {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { KindChips(kind) { kind = it } }
        TitleRows(store.ranked(all.filter { kind.has(it) }, p), store, p, way)
    }
}

// ---- Watched

@Composable
fun WatchedPage(store: Store, way: Way) = PageOf(tr("Watched", "شاهدته"), action = { AddButton(tr("I watched…", "شاهدت…")) { way.editing = Title(name = "", shelf = Shelf.WATCHED) } }) {
    var part by remember { mutableStateOf(Shelf.WATCHED) }
    var kind by remember { mutableStateOf(Kind.ALL) }
    val p = store.profile()
    val all = store.shelf(part)
    Segments(listOf(Shelf.WATCHED, Shelf.ARCHIVE).map { it to "${shelfName(it)} ${store.shelf(it).size}" }, part) { part = it }
    if (all.isEmpty()) {
        if (part == Shelf.WATCHED) EmptyCard(Icons.Filled.Star, tr("Rate what you have watched", "قيّم ما شاهدته"), tr("Every title you rate teaches the app your taste.", "كل عمل تقيّمه يعلّم التطبيق ذائقتك."),
            tr("Add what I watched", "أضف ما شاهدته")) { way.editing = Title(name = "", shelf = Shelf.WATCHED) }
        else EmptyCard(Icons.Filled.Inventory2, tr("The archive is empty", "الأرشيف خالٍ"), tr("What you set aside waits here.", "ما تضعه جانبًا ينتظر هنا."))
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { KindChips(kind) { kind = it } }
        TitleRows(all.filter { kind.has(it) }, store, p, way, part == Shelf.ARCHIVE)
    }
}

// ---- Discover: the app's own list with no key, and every film and series on TMDb with the user's free key

@Composable
fun DiscoverPage(store: Store, way: Way) = PageOf(tr("Discover", "اكتشف")) {
    val apiKey = store.settings.value.tmdbKey
    val p = store.profile()
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf(emptyList<Title>()) }
    var searched by remember { mutableStateOf("") }
    var trending by remember { mutableStateOf(emptyList<Title>()) }
    var error by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var kind by remember { mutableStateOf(Kind.ALL) }
    var genre by remember { mutableStateOf<String?>(null) }
    var asked by remember { mutableIntStateOf(0) }
    val words = query.trim()
    LaunchedEffect(apiKey) {
        if (apiKey.isBlank()) trending = emptyList()
        else runCatching { Catalog.trending(apiKey, Lang.arabic) }.onSuccess { trending = it; error = "" }.onFailure { error = it.message.orEmpty() }
    }
    LaunchedEffect(asked) {
        if (asked == 0 || apiKey.isBlank() || words.isEmpty()) return@LaunchedEffect
        busy = true; error = ""
        runCatching { Catalog.search(apiKey, words, Lang.arabic) }.onSuccess { results = it; searched = words }.onFailure { error = it.message.orEmpty() }
        busy = false
    }
    SearchField(query, { query = it }) { asked++ }
    if (error.isNotEmpty()) Small(error, color = look.bad)
    val fresh = Picks.all().filter { store.known(it) == null }
    if (words.isNotEmpty()) {
        val own = (store.titles + fresh).filter { it.name.contains(words, ignoreCase = true) }
        val found = if (searched == words) results else emptyList()
        TitleRows(found.ifEmpty { own }, store, p, way)
        if (busy) CircularProgressIndicator(Modifier.align(Alignment.CenterHorizontally))
        else if (found.isEmpty() && own.isEmpty()) Text(if (apiKey.isBlank()) tr("Not in the app's list. Add your free TMDb key below, or add it by hand in My lists.", "ليس في قائمة التطبيق. أضف مفتاح TMDb المجاني من الأسفل، أو أضفه بنفسك من «قوائمي».")
            else tr("Press search on the keyboard to look on TMDb.", "اضغط بحث في لوحة المفاتيح للبحث في TMDb."), Modifier.padding(vertical = 12.dp), color = look.dim, fontSize = 14.sp)
    } else {
        Row(Modifier.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
            KindChips(kind) { kind = it }
            Box(Modifier.width(1.dp).height(26.dp).background(look.line))
            GENRES.forEach { g -> Choice(genreLabel(g), genre == g, "genre-$g") { genre = if (genre == g) null else g } }
        }
        fun shown(t: Title) = kind.has(t) && (genre == null || genre in t.genres)
        if (trending.isNotEmpty()) { Heading(tr("New this week", "الجديد هذا الأسبوع"), "TMDb"); TitleRows(store.ranked(trending.filter(::shown), p), store, p, way) }
        Heading(if (p.rated == 0) tr("Worth your time", "تستحق وقتك") else tr("Suits you", "يناسبك"), tr("from the app's list", "من قائمة التطبيق"))
        val picks = store.ranked(fresh.filter(::shown), p)
        if (picks.isEmpty()) Small(tr("Nothing left here with this filter.", "لم يبق شيء هنا بهذا الاختيار."))
        TitleRows(picks, store, p, way)
    }
    if (apiKey.isBlank()) Rows {
        RowLine(Icons.Filled.Key, tr("Search every film and series", "ابحث في كل الأفلام والمسلسلات"),
            tr("With your own free TMDb key: posters, ratings and what's new", "بمفتاح TMDb المجاني الخاص بك: الملصقات والتقييمات والجديد"), true) { way.page = Page.SETTINGS }
    }
}
