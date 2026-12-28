package com.ibnkabed.cinemataste

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.StarOutline
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.compositeOver
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import coil3.compose.AsyncImage
import java.time.LocalDate

@Composable
fun Stars(value: Int, size: Int = 18, change: ((Int) -> Unit)? = null) = Row {
    (1..5).forEach { i ->
        val icon = if (i <= value) Icons.Filled.Star else Icons.Outlined.StarOutline
        if (change == null) Icon(icon, null, Modifier.size(size.dp), tint = look.star)
        else Box(Modifier.size(width = maxOf(size + 6, 36).dp, height = 44.dp).testTag("star-$i").clickable(role = Role.Button) { change(i) }, Alignment.Center) {
            Icon(icon, tr("$i of 5", "$i من 5"), Modifier.size(size.dp), tint = look.star)
        }
    }
}

@Composable
fun scoreColor(s: Int) = if (s >= 70) look.good else if (s >= 45) look.gold else look.bad

/** The poster from TMDb, or a tile in the colour and sign of the title's first genre. */
@Composable
fun Poster(t: Title, width: Dp) {
    val (icon, color) = genreSign(t.genres.firstOrNull())
    Box(Modifier.size(width, width * 1.5f).clip(RoundedCornerShape(10.dp)).background(Brush.verticalGradient(listOf(color, color.copy(alpha = 0.72f).compositeOver(Color.Black)))), Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(width * 0.08f)) {
            Icon(if (t.genres.isEmpty() && t.series) Icons.Filled.Tv else icon, null, Modifier.size(width * 0.36f), tint = Color.White.copy(alpha = 0.92f))
            if (width >= 90.dp) Text(t.name, Modifier.padding(horizontal = 6.dp), color = Color.White.copy(alpha = 0.92f), fontSize = (width.value * 0.115f).sp, lineHeight = (width.value * 0.15f).sp,
                fontWeight = FontWeight.Bold, textAlign = TextAlign.Center, maxLines = 3, overflow = TextOverflow.Ellipsis)
        }
        if (t.poster.isNotBlank()) AsyncImage(t.poster, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
    }
}

/** One title in a list: poster, what it is, one line about it, and how well it fits. */
@Composable
fun TitleRow(t: Title, score: Int?, showsScore: Boolean = true, click: () -> Unit) = Column(Modifier.clickable(role = Role.Button, onClick = click)) {
    Row(Modifier.padding(vertical = 12.dp), Arrangement.spacedBy(12.dp)) {
        Poster(t, 66.dp)
        Column(Modifier.weight(1f), Arrangement.spacedBy(3.dp)) {
            Text(t.name, fontSize = 16.sp, fontWeight = FontWeight.Bold, maxLines = 2)
            Small(metaLine(t))
            if (t.watched && t.rating > 0) Stars(t.rating, 15)
            val line = if (t.watched && t.note.isNotEmpty()) t.note else t.synopsis
            if (line.isNotEmpty()) Text(line, color = look.ink.copy(alpha = 0.8f), fontSize = 13.sp, lineHeight = 19.sp, maxLines = 2, overflow = TextOverflow.Ellipsis)
            if (t.newSeason || t.inLibrary) Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                if (t.newSeason) Pill(tr("New season", "موسم جديد"), look.good)
                if (t.inLibrary) Pill(tr("In your library", "في مكتبتك"), look.gold)
            }
        }
        if (showsScore) Column(Modifier.widthIn(min = 44.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(score?.toString() ?: "–", color = score?.let { scoreColor(it) } ?: look.dim, fontSize = 25.sp, fontWeight = FontWeight.ExtraBold)
            Text(tr("fit", "يناسبك"), color = look.dim, fontSize = 11.sp)
        }
    }
    HorizontalDivider(color = look.line)
}

@Composable
fun fieldColors() = OutlinedTextFieldDefaults.colors(focusedContainerColor = look.card, unfocusedContainerColor = look.card, focusedBorderColor = look.gold, unfocusedBorderColor = look.line, unfocusedLabelColor = look.dim, focusedLabelColor = look.gold)

@Composable
fun SearchField(value: String, change: (String) -> Unit, search: () -> Unit) {
    val keyboard = LocalSoftwareKeyboardController.current
    OutlinedTextField(value, change, Modifier.fillMaxWidth().testTag("search"), placeholder = { Text(tr("Search films and series", "ابحث عن فيلم أو مسلسل"), color = look.dim) }, singleLine = true,
        leadingIcon = { Icon(Icons.Filled.Search, null, tint = look.dim) }, trailingIcon = { if (value.isNotEmpty()) IconButton({ change("") }) { Icon(Icons.Filled.Cancel, tr("Clear", "مسح"), tint = look.dim) } },
        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search), keyboardActions = KeyboardActions(onSearch = { keyboard?.hide(); search() }), shape = RoundedCornerShape(14.dp), colors = fieldColors())
}

// ---- One title

@Composable
fun TitlePage(start: Title, store: Store, way: Way) {
    var fetched by remember { mutableStateOf<Title?>(null) }     // details of a title that is not in the journal yet
    val mine = store.known(start)
    val t = mine ?: fetched ?: start
    val p = store.profile()
    val apiKey = store.settings.value.tmdbKey
    LaunchedEffect(start.id) {
        if (apiKey.isBlank() || !(t.tmdbId == null || t.genres.isEmpty() || t.series)) return@LaunchedEffect
        runCatching { Catalog.details(apiKey, Catalog.matched(apiKey, t, Lang.arabic), Lang.arabic) }.onSuccess { full ->
            // The user may have acted while the details were coming: only what was fetched is written over.
            val now = store.known(start)
            if (now == null) fetched = full
            else store.upsert(now.copy(tmdbId = full.tmdbId, poster = full.poster, score = full.score, seasons = maxOf(full.seasons, now.seasons), genres = now.genres.ifEmpty { full.genres }, synopsis = now.synopsis.ifBlank { full.synopsis }))
        }
    }
    PageOf(if (t.series) tr("Series", "مسلسل") else tr("Film", "فيلم"), { way.back() }, {
        if (mine != null) {
            var open by remember { mutableStateOf(false) }
            Box {
                IconButton({ open = true }) { Icon(Icons.Filled.MoreVert, tr("More actions", "إجراءات")) }
                DropdownMenu(open, { open = false }) {
                    DropdownMenuItem({ Text(tr("Edit", "تعديل")) }, { open = false; way.editing = mine })
                    DropdownMenuItem({ Text(tr("Delete", "حذف"), color = look.bad) }, { open = false; way.delete(mine) })
                }
            }
        }
    }) {
        Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            Poster(t, 118.dp)
            Column(Modifier.weight(1f), Arrangement.spacedBy(6.dp)) {
                Text(t.name, fontSize = 22.sp, lineHeight = 29.sp, fontWeight = FontWeight.Bold)
                Small(metaLine(t))
                if (t.watched && t.rating > 0) Stars(t.rating, 21)
                if (mine != null) Pill(shelfName(mine.shelf), look.gold)
                if (t.inLibrary) Pill(tr("In your library", "في مكتبتك"), look.good)
            }
        }
        if (t.synopsis.isNotBlank()) Text(t.synopsis, fontSize = 16.sp, lineHeight = 25.sp)
        Actions(t, mine != null, way)
        if (!t.watched) WhyCard(t, store.shownScore(t, p), reasons(t, p))
        if (t.series && t.seasons > 0 && mine != null) Panel {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(tr("Seasons", "المواسم"), fontWeight = FontWeight.Bold)
                    Small(tr("Watched ${t.seasonsWatched} of ${t.seasons}", "شاهدت ${t.seasonsWatched} من ${t.seasons}"))
                }
                FilledTonalIconButton({ store.upsert(t.copy(seasonsWatched = t.seasonsWatched - 1)) }, enabled = t.seasonsWatched > 0) { Icon(Icons.Filled.Remove, tr("One season less", "موسم أقل")) }
                FilledTonalIconButton({ store.upsert(t.copy(seasonsWatched = t.seasonsWatched + 1)) }, enabled = t.seasonsWatched < t.seasons) { Icon(Icons.Filled.Add, tr("One season more", "موسم إضافي")) }
            }
        }
        if (t.lenses.isNotEmpty()) Panel {
            Text(tr("What mattered", "ما الذي أثّر فيك"), fontWeight = FontWeight.Bold)
            Lens.entries.forEach { l -> t.lenses[l]?.let { v -> Row(Modifier.padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically) { Text(lensLabel(l), Modifier.weight(1f), fontSize = 14.sp); Stars(v, 17) } } }
        }
        if (t.note.isNotBlank()) Panel { Text(tr("Your note", "ملاحظتك"), fontWeight = FontWeight.Bold); Text(t.note, Modifier.padding(top = 5.dp), fontSize = 14.sp, lineHeight = 21.sp) }
    }
}

/** The likely action in gold, the others beside each other under it. */
@Composable
private fun Actions(t: Title, saved: Boolean, way: Way) = Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
    @Composable fun move(s: Shelf, label: String, m: Modifier, main: Boolean = false) = MainButton(label, m, quiet = !main) { way.move(t, s) }
    @Composable fun rate(label: String, m: Modifier, main: Boolean = false) = MainButton(label, m, quiet = !main) { way.editing = if (t.watched) t else t.copy(shelf = Shelf.WATCHED, added = LocalDate.now()) }
    val wide = Modifier.fillMaxWidth()
    val want = tr("I want to watch it", "أريد مشاهدته"); val seen = tr("I watched it", "شاهدته"); val no = tr("Not for me", "لا يناسبني")
    @Composable fun pair(content: @Composable RowScope.() -> Unit) = Row(horizontalArrangement = Arrangement.spacedBy(8.dp), content = content)
    when (if (saved) t.shelf else null) {
        null -> { move(Shelf.QUEUE, want, wide, true); pair { move(Shelf.WATCHLIST, tr("Consider it", "قيد النظر"), Modifier.weight(1f)); rate(seen, Modifier.weight(1f)) } }
        Shelf.WATCHLIST -> { move(Shelf.QUEUE, want, wide, true); pair { rate(seen, Modifier.weight(1f)); move(Shelf.ARCHIVE, no, Modifier.weight(1f)) } }
        Shelf.QUEUE -> { rate(seen, wide, true); pair { move(Shelf.WATCHLIST, tr("Not sure yet", "لست متأكدًا"), Modifier.weight(1f)); move(Shelf.ARCHIVE, no, Modifier.weight(1f)) } }
        Shelf.WATCHED -> pair { rate(tr("Change my rating", "غيّر تقييمي"), Modifier.weight(1f)); move(Shelf.ARCHIVE, tr("Archive", "أرشفة"), Modifier.weight(1f)) }
        Shelf.ARCHIVE -> { move(Shelf.WATCHLIST, tr("Bring it back", "أعده للنظر"), wide, true); rate(seen, wide) }
    }
}

@Composable
private fun WhyCard(t: Title, score: Int?, reasons: List<Reason>) = Panel {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(tr("How it fits you", "كم يناسبك"), Modifier.weight(1f), fontSize = 17.sp, fontWeight = FontWeight.Bold)
        if (score != null) { Text("$score", color = scoreColor(score), fontSize = 32.sp, fontWeight = FontWeight.ExtraBold); Small(tr("of 100", "من 100")) }
    }
    if (reasons.isEmpty()) Text(tr("Rate a title that shares a genre with this one, and the number appears here with its reasons.", "قيّم عملًا من تصنيف هذا العمل، فيظهر الرقم هنا بأسبابه."), color = look.dim, fontSize = 14.sp, lineHeight = 21.sp)
    reasons.forEach { r ->
        Row(Modifier.padding(top = 7.dp), Arrangement.spacedBy(8.dp)) {
            Icon(if (r.helps) Icons.Filled.ArrowCircleUp else Icons.Filled.ArrowCircleDown, null, Modifier.size(20.dp), tint = if (r.helps) look.good else look.bad)
            Text(r.text, fontSize = 14.sp, lineHeight = 21.sp)
        }
    }
    if (reasons.isNotEmpty()) Small(tr("Worked out on the phone from your own ratings.", "محسوب في الجوال من تقييماتك أنت."), Modifier.padding(top = 8.dp))
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun TitleEditor(start: Title, store: Store, done: () -> Unit) {
    val watched = start.shelf == Shelf.WATCHED
    var name by remember { mutableStateOf(start.name) }
    var year by remember { mutableStateOf(start.year?.toString() ?: "") }
    var series by remember { mutableStateOf(start.series) }
    var rating by remember { mutableIntStateOf(start.rating) }
    val lenses = remember { mutableStateMapOf<Lens, Int>().apply { putAll(start.lenses) } }
    val genres = remember { mutableStateListOf<String>().apply { addAll(start.genres) } }
    var synopsis by remember { mutableStateOf(start.synopsis) }
    var note by remember { mutableStateOf(start.note) }
    @Composable fun part(text: String) = Text(text, Modifier.padding(top = 6.dp), fontWeight = FontWeight.Bold)
    Dialog(done, DialogProperties(usePlatformDefaultWidth = false)) {
        Surface(Modifier.padding(16.dp).fillMaxWidth(), RoundedCornerShape(24.dp), color = look.page, contentColor = look.ink) {
            Column(Modifier.padding(18.dp)) {
                Text(if (watched) tr("I watched…", "شاهدت…") else tr("Add a title", "إضافة عمل"), fontSize = 20.sp, fontWeight = FontWeight.Bold)
                Column(Modifier.weight(1f, false).verticalScroll(rememberScrollState()).padding(top = 8.dp), Arrangement.spacedBy(8.dp)) {
                    if (watched) Box(Modifier.fillMaxWidth(), Alignment.Center) { Stars(rating, 38) { rating = it } }
                    OutlinedTextField(name, { name = it }, Modifier.fillMaxWidth(), label = { Text(tr("Title", "العنوان")) }, singleLine = true, shape = RoundedCornerShape(14.dp), colors = fieldColors())
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                        OutlinedTextField(year, { year = it.filter(Char::isDigit).take(4) }, Modifier.width(110.dp), label = { Text(tr("Year", "السنة")) }, singleLine = true,
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), shape = RoundedCornerShape(14.dp), colors = fieldColors())
                        Box(Modifier.weight(1f).padding(top = 8.dp)) { Segments(listOf(false to tr("Film", "فيلم"), true to tr("Series", "مسلسل")), series) { series = it } }
                    }
                    part(tr("Genres", "التصنيفات"))
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        GENRES.forEach { g -> Choice(genreLabel(g), g in genres, "pick-$g") { if (g in genres) genres.remove(g) else genres.add(g) } }
                    }
                    if (watched) {
                        part(tr("What mattered (optional)", "ما الذي أثّر فيك (اختياري)"))
                        Lens.entries.forEach { l ->
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Text(lensLabel(l), Modifier.weight(1f), fontSize = 14.sp)
                                Stars(lenses[l] ?: 0, 24) { v -> if (lenses[l] == v) lenses.remove(l) else lenses[l] = v }
                            }
                        }
                    }
                    if (watched) OutlinedTextField(note, { note = it }, Modifier.fillMaxWidth(), label = { Text(tr("Your note (why you liked it or not)", "ملاحظتك (لماذا أعجبك أو لم يعجبك)")) }, minLines = 2, shape = RoundedCornerShape(14.dp), colors = fieldColors())
                    else OutlinedTextField(synopsis, { synopsis = it }, Modifier.fillMaxWidth(), label = { Text(tr("What is it about?", "عمّ يدور؟")) }, minLines = 3, shape = RoundedCornerShape(14.dp), colors = fieldColors())
                }
                Row(Modifier.padding(top = 14.dp), Arrangement.spacedBy(8.dp)) {
                    MainButton(tr("Cancel", "إلغاء"), Modifier.weight(1f), quiet = true, click = done)
                    MainButton(tr("Save", "حفظ"), Modifier.weight(1f), enabled = name.isNotBlank() && (!watched || rating > 0)) {
                        store.upsert(start.copy(name = name.trim(), year = year.toIntOrNull(), series = series, rating = rating, lenses = lenses.toMap(), genres = genres.toList(), synopsis = synopsis.trim(), note = note.trim(),
                            seasonsWatched = if (watched && series && start.seasonsWatched == 0) start.seasons else start.seasonsWatched))
                        done()
                    }
                }
            }
        }
    }
}
