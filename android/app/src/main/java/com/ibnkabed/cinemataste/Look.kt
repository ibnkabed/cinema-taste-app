package com.ibnkabed.cinemataste

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Cinema Taste's own colours: a dark hall with gold light, and a warm paper look for the day. */
data class Palette(
    val page: Color, val card: Color, val inner: Color, val line: Color, val ink: Color, val dim: Color,
    /** Gold as text; [Gold] is the surface, with [OnGold] on it. */
    val gold: Color, val star: Color, val good: Color, val bad: Color,
)

val Gold = Color(0xFFE0AB4F)
val OnGold = Color(0xFF1A1204)

private val Light = Palette(Color(0xFFF7F4EC), Color(0xFFFFFFFF), Color(0xFFEFE9DB), Color(0xFFE2DBCA), Color(0xFF1B1A17), Color(0xFF676154), Color(0xFF855500), Color(0xFFC98A16), Color(0xFF237A53), Color(0xFFB83F48))
private val Dark = Palette(Color(0xFF04060D), Color(0xFF0B1223), Color(0xFF16223D), Color(0xFF1D2942), Color(0xFFEEF4FD), Color(0xFF93A2BD), Color(0xFFF7D28D), Gold, Color(0xFF5FC39A), Color(0xFFE5777F))

val LocalLook = staticCompositionLocalOf { Light }
val look: Palette @Composable @ReadOnlyComposable get() = LocalLook.current

@Composable
fun CinemaTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    val p = if (dark) Dark else Light
    val base = if (dark) darkColorScheme() else lightColorScheme()
    val scheme = base.copy(
        primary = p.gold, onPrimary = p.page, primaryContainer = p.inner, onPrimaryContainer = p.ink, secondary = p.gold, secondaryContainer = p.inner, onSecondaryContainer = p.gold,
        background = p.page, onBackground = p.ink, surface = p.page, onSurface = p.ink, surfaceVariant = p.inner, onSurfaceVariant = p.dim, outline = p.dim, outlineVariant = p.line,
        surfaceContainerLowest = p.card, surfaceContainerLow = p.card, surfaceContainer = p.card, surfaceContainerHigh = p.card, surfaceContainerHighest = p.card, error = p.bad, surfaceTint = p.card,
    )
    CompositionLocalProvider(LocalLook provides p) { MaterialTheme(colorScheme = scheme) { Surface(color = p.page, contentColor = p.ink, content = content) } }
}

private val round = RoundedCornerShape(18.dp)

/** The app's card: flat, with a thin line around it. */
@Composable
fun Panel(modifier: Modifier = Modifier, padding: Dp = 14.dp, click: (() -> Unit)? = null, content: @Composable ColumnScope.() -> Unit) =
    Column(modifier.fillMaxWidth().clip(round).background(look.card).border(1.dp, look.line, round).let { if (click != null) it.clickable(role = Role.Button, onClick = click) else it }.padding(padding), content = content)

@Composable
fun Small(text: String, modifier: Modifier = Modifier, color: Color = look.dim) = Text(text, modifier, color = color, fontSize = 13.sp, lineHeight = 19.sp)

@Composable
fun Pill(text: String, color: Color = look.dim) =
    Text(text, Modifier.background(color.copy(alpha = 0.14f), RoundedCornerShape(8.dp)).padding(horizontal = 9.dp, vertical = 3.dp), color = color, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)

@Composable
fun RoundIcon(icon: ImageVector, color: Color = look.gold, size: Dp = 38.dp) =
    Box(Modifier.size(size).background(color.copy(alpha = 0.14f), CircleShape), Alignment.Center) { Icon(icon, null, Modifier.size(size * 0.53f), tint = color) }

@Composable
fun <T> Segments(items: List<Pair<T, String>>, chosen: T, choose: (T) -> Unit) =
    Row(Modifier.fillMaxWidth().background(look.card, RoundedCornerShape(14.dp)).border(1.dp, look.line, RoundedCornerShape(14.dp)).padding(3.dp), Arrangement.spacedBy(3.dp)) {
        items.forEach { (value, title) ->
            val on = value == chosen
            Box(Modifier.weight(1f).heightIn(min = 44.dp).clip(RoundedCornerShape(11.dp)).background(if (on) Gold else Color.Transparent).clickable(role = Role.Tab) { choose(value) }.semantics { selected = on }, Alignment.Center) {
                Text(title, color = if (on) OnGold else look.dim, fontSize = 14.sp, fontWeight = if (on) FontWeight.SemiBold else FontWeight.Normal, maxLines = 1)
            }
        }
    }

@Composable
fun MainButton(text: String, modifier: Modifier = Modifier, quiet: Boolean = false, enabled: Boolean = true, click: () -> Unit) =
    Button(click, modifier.heightIn(min = 48.dp), enabled, RoundedCornerShape(14.dp), if (quiet) ButtonDefaults.buttonColors(look.inner, look.ink) else ButtonDefaults.buttonColors(Gold, OnGold, Gold.copy(alpha = 0.45f), OnGold),
        elevation = null, contentPadding = PaddingValues(horizontal = 14.dp)) { Text(text, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center) }

/** A page with nothing in it yet: what it is for, and the first step. */
@Composable
fun EmptyCard(icon: ImageVector, title: String, text: String, button: String = "", click: () -> Unit = {}) = Panel(padding = 22.dp) {
    Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(8.dp), Alignment.CenterHorizontally) {
        RoundIcon(icon, size = 56.dp)
        Text(title, fontSize = 19.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
        Text(text, color = look.dim, fontSize = 14.sp, lineHeight = 21.sp, textAlign = TextAlign.Center)
        if (button.isNotEmpty()) MainButton(button, Modifier.fillMaxWidth().padding(top = 8.dp), click = click)
    }
}

/** Rows in one card, with a line between them. */
@Composable
fun Rows(content: @Composable ColumnScope.() -> Unit) = Column(Modifier.fillMaxWidth().clip(round).background(look.card).border(1.dp, look.line, round), content = content)

@Composable
fun RowLine(icon: ImageVector, title: String, text: String, first: Boolean = false, click: () -> Unit) {
    if (!first) HorizontalDivider(color = look.line)
    Row(Modifier.fillMaxWidth().clickable(role = Role.Button, onClick = click).padding(horizontal = 13.dp, vertical = 11.dp), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
        RoundIcon(icon)
        Column(Modifier.weight(1f)) { Text(title, fontWeight = FontWeight.SemiBold); Small(text) }
        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = look.dim)
    }
}

@Composable
fun Heading(title: String, small: String = "", action: String = "", click: () -> Unit = {}) = Row(Modifier.fillMaxWidth().padding(top = 10.dp).heightIn(min = 32.dp), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
    Text(title, if (small.isEmpty()) Modifier.weight(1f) else Modifier, fontSize = 17.sp, fontWeight = FontWeight.Bold)
    if (small.isNotEmpty()) Small(small, Modifier.weight(1f))
    if (action.isNotEmpty()) Text(action, Modifier.clickable(role = Role.Button, onClick = click).padding(horizontal = 6.dp, vertical = 8.dp), color = look.gold, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
}

@Composable
fun Choice(label: String, selected: Boolean, tag: String = "", click: () -> Unit) =
    Box(Modifier.heightIn(min = 44.dp).clip(RoundedCornerShape(13.dp)).background(if (selected) Gold else look.card).border(1.dp, if (selected) Gold else look.line, RoundedCornerShape(13.dp))
        .testTag(tag).clickable(role = Role.Tab, onClick = click).semantics { this.selected = selected }.padding(horizontal = 14.dp), Alignment.Center) {
        Text(label, color = if (selected) OnGold else look.ink, fontSize = 14.sp, fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal, maxLines = 1)
    }
