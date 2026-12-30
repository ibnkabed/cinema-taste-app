package com.ibnkabed.cinemataste

import android.content.Intent
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import java.time.LocalDate
import kotlin.math.abs

@Composable
fun MorePage(way: Way) = PageOf(tr("More", "المزيد")) {
    val context = LocalContext.current
    Rows {
        RowLine(Icons.Filled.BarChart, tr("My taste", "ذائقتي"), tr("What you rate highest, and lowest", "ما تعطيه أعلى تقييم وأدناه"), true) { way.page = Page.TASTE }
        RowLine(Icons.Filled.Key, tr("TMDb and my library", "TMDb ومكتبتي"), tr("Your free key, and Jellyfin if you have it", "مفتاحك المجاني، وJellyfin إن كان لديك")) { way.page = Page.SETTINGS }
        RowLine(Icons.Filled.Sms, tr("Support", "الدعم الفني"), tr("Report a problem or ask a question", "بلّغ عن مشكلة أو اسأل سؤالًا")) { Support.open(context) }
        RowLine(Icons.Filled.Info, tr("About and data", "عن التطبيق والبيانات"), tr("Backup, import, delete, source code", "نسخة محفوظة، واستيراد، وحذف، والكود")) { way.page = Page.ABOUT }
    }
}

/** How the user rates a genre or a lens, as a bar from its middle: past it toward the end is liked, before it is not. */
@Composable
fun AffinityBar(label: String, value: Double) = Row(Modifier.fillMaxWidth().padding(vertical = 6.dp), Arrangement.spacedBy(10.dp), Alignment.CenterVertically) {
    Text(label, Modifier.width(104.dp), fontSize = 14.sp)
    Row(Modifier.weight(1f).height(10.dp).background(look.inner, RoundedCornerShape(5.dp)), verticalAlignment = Alignment.CenterVertically) {
        val share = abs(value).toFloat().coerceIn(0.03f, 1f)
        Box(Modifier.weight(1f).fillMaxHeight(), Alignment.CenterEnd) { if (value < 0) Box(Modifier.fillMaxWidth(share).fillMaxHeight().background(look.bad, RoundedCornerShape(5.dp))) }
        Box(Modifier.width(1.5.dp).fillMaxHeight().background(look.dim))
        Box(Modifier.weight(1f).fillMaxHeight(), Alignment.CenterStart) { if (value >= 0) Box(Modifier.fillMaxWidth(share).fillMaxHeight().background(look.good, RoundedCornerShape(5.dp))) }
    }
    Text(oneDigit(3 + 2 * value), Modifier.width(30.dp), fontSize = 14.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.End)
}

@Composable
fun TastePage(store: Store, way: Way) = PageOf(tr("My taste", "ذائقتي"), { way.back() }) {
    val p = store.profile()
    if (p.rated == 0) EmptyCard(Icons.Filled.BarChart, tr("Your taste appears here", "هنا تظهر ذائقتك"), tr("Rate a few titles to see it.", "قيّم بضعة أعمال لتراها."), tr("Open Discover", "افتح «اكتشف»")) { way.go(Tab.DISCOVER) }
    else {
        Small(tr("From ${counted(p.rated, "title", "titles", "", "", "", "")} you rated, ${oneDigit(p.mean)} of 5 on average",
            "من ${counted(p.rated, "", "", "عمل واحد قيّمته", "عملين قيّمتهما", "أعمال قيّمتها", "عملًا قيّمته")}، ومتوسطك ${oneDigit(p.mean)} من 5"))
        if (p.genre.isNotEmpty()) Panel {
            Text(tr("Genres", "التصنيفات"), Modifier.padding(bottom = 6.dp), fontWeight = FontWeight.Bold)
            p.genre.entries.sortedByDescending { it.value }.forEach { AffinityBar(genreLabel(it.key), it.value) }
        }
        if (p.lens.isNotEmpty()) Panel {
            Text(tr("What matters to you", "ما يهمّك"), Modifier.padding(bottom = 6.dp), fontWeight = FontWeight.Bold)
            p.lens.entries.sortedByDescending { it.value }.forEach { AffinityBar(lensLabel(it.key), it.value) }
        }
        Small(tr("Average stars you gave. Past the middle line is what you like.", "متوسط النجوم التي أعطيتها. وما تجاوز خط المنتصف هو ما تحبه."))
    }
}

@Composable
fun SettingsPage(store: Store, way: Way) = PageOf(tr("TMDb and my library", "TMDb ومكتبتي"), { way.back() }) {
    var s by remember { mutableStateOf(store.settings.value) }
    val scope = rememberCoroutineScope()
    var status by remember { mutableStateOf("") }
    @Composable fun field(value: String, label: String, change: (String) -> Unit) =
        OutlinedTextField(value, { change(it.trim()) }, Modifier.fillMaxWidth(), label = { Text(label) }, singleLine = true, shape = RoundedCornerShape(14.dp), colors = fieldColors())
    Heading("TMDb")
    field(s.tmdbKey, tr("TMDb API key", "مفتاح TMDb")) { s = s.copy(tmdbKey = it) }
    Small(tr("A free API key from themoviedb.org (Settings › API) adds search, posters and what's new. It stays on this phone.", "مفتاح مجاني من themoviedb.org (الإعدادات › API) يضيف البحث والملصقات والجديد، ويبقى على هذا الجوال."))
    Heading(tr("My library (Jellyfin, optional)", "مكتبتي (Jellyfin، اختياري)"))
    field(s.jellyfinUrl, tr("Server address (http://…:8096)", "عنوان الخادم (http://…:8096)")) { s = s.copy(jellyfinUrl = it) }
    field(s.jellyfinKey, tr("Jellyfin API key", "مفتاح Jellyfin")) { s = s.copy(jellyfinKey = it) }
    MainButton(tr("Save", "حفظ"), Modifier.fillMaxWidth()) { store.setSettings(s); status = tr("Saved", "حُفظ") }
    if (s.jellyfinUrl.isNotBlank() && s.jellyfinKey.isNotBlank()) MainButton(tr("Sync library", "زامن المكتبة"), Modifier.fillMaxWidth(), quiet = true) {
        store.setSettings(s)
        scope.launch {
            runCatching { Catalog.jellyfinTmdbIds(s.jellyfinUrl, s.jellyfinKey) }.onSuccess { ids ->
                store.titles.toList().forEach { t -> val inLib = t.tmdbId != null && t.tmdbId in ids; if (inLib != t.inLibrary) store.update(t.copy(inLibrary = inLib)) }
                status = tr("Your library has ${ids.size} titles", "مكتبتك فيها ${ids.size} عملًا")
            }.onFailure { status = it.message.orEmpty() }
        }
    }
    if (status.isNotEmpty()) Small(status)
}

@Composable
fun AboutPage(store: Store, way: Way) = PageOf(tr("About and data", "عن التطبيق والبيانات"), { way.back() }) {
    val context = LocalContext.current
    var status by remember { mutableStateOf("") }
    var confirm by remember { mutableStateOf(false) }
    val save = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        if (uri != null) status = runCatching { context.contentResolver.openOutputStream(uri)!!.use { it.write(store.exportJson().toByteArray()) } }.fold({ tr("Exported", "صُدّر الدفتر") }, { it.message.orEmpty() })
    }
    val load = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) status = runCatching { context.contentResolver.openInputStream(uri)!!.use { store.importJson(it.readBytes().decodeToString()) } }
            .fold({ tr("Imported", "استُورد الدفتر") }, { tr("This file isn't a Cinema Taste journal", "هذا الملف ليس دفتر الذائقة السينمائية") })
    }
    Panel {
        Text(tr("Cinema Taste is your film and series journal. Rate what you watch and what mattered in it, keep what you want to watch, and see which titles fit your taste and why.\n\nYour journal stays on this phone. Nothing is uploaded, and there is no AI model in this app.",
            "الذائقة السينمائية دفترك للأفلام والمسلسلات: قيّم ما تشاهده وما أثّر فيك منه، واحفظ ما تريد مشاهدته، واعرف ما يناسب ذائقتك ولماذا.\n\nدفترك يبقى على هذا الجوال، ولا يُرفع منه شيء، ولا نموذج ذكاء اصطناعي في هذا التطبيق."), fontSize = 15.sp, lineHeight = 24.sp)
    }
    Rows {
        RowLine(Icons.Filled.Upload, tr("Export journal", "تصدير الدفتر"), tr("Your titles in one file, without your keys", "أعمالك في ملف واحد، بلا مفاتيحك"), true) { save.launch("cinema-taste-${LocalDate.now()}.json") }
        RowLine(Icons.Filled.Download, tr("Import journal", "استيراد الدفتر"), tr("From an exported file; it replaces the current titles", "من ملف مصدَّر، ويحل محل الأعمال الحالية")) { load.launch(arrayOf("application/json", "application/octet-stream", "text/plain")) }
        RowLine(Icons.Filled.Code, tr("Source code on GitHub", "الكود المصدري على GitHub"), "ibnkabed/cinema-taste-app") { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://github.com/ibnkabed/cinema-taste-app"))) }
    }
    if (status.isNotEmpty()) Small(status)
    TextButton({ confirm = true }) { Text(tr("Delete all titles", "حذف كل الأعمال"), color = look.bad) }
    Small("Cinema Taste ${BuildConfig.VERSION_NAME} · Copyright (c) 2026 IbnKabed")
    Small(tr("Film data from TMDb when you add your key. This product uses the TMDb API but is not endorsed or certified by TMDb.", "بيانات الأفلام من TMDb عند إضافة مفتاحك. يستخدم هذا التطبيق واجهة TMDb دون أن تعتمده TMDb أو تصادق عليه."))
    if (confirm) AlertDialog({ confirm = false }, { TextButton({ store.clear(); confirm = false }) { Text(tr("Delete", "حذف"), color = look.bad) } },
        dismissButton = { TextButton({ confirm = false }) { Text(tr("Cancel", "إلغاء")) } }, text = { Text(tr("Delete every title from this phone?", "حذف كل الأعمال من هذا الجوال؟")) })
}
