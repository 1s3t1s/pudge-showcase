package demo.pudge.showcase

import android.graphics.BitmapFactory
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlin.math.roundToInt

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            MaterialTheme(colorScheme = lightColorScheme(
                primary = Color(0xFF8B3752), background = Color(0xFFFFF8EE),
                onBackground = Color(0xFF432637), surface = Color(0xFFFFF8EE)
            )) { Showcase() }
        }
    }
}

private val phases = listOf("Dawn", "Day", "Dusk", "Night")
private data class Motion(val frames: Int, val interval: Long, val line: String, val next: String? = "idle")
private val motions = mapOf(
    "idle" to Motion(6, 185, "Tap Pudge for a boop", null),
    "pet" to Motion(8, 160, "That tickles!"),
    "berry" to Motion(8, 185, "One tiny tart."),
    "tuck" to Motion(8, 195, "Five more minutes…", "sleep"),
    "sleep" to Motion(8, 440, "Snork…", null),
    "wake" to Motion(8, 195, "There you are!")
)

@Composable private fun art(name: String): androidx.compose.ui.graphics.ImageBitmap {
    val context = LocalContext.current
    return remember(name) {
        context.assets.open(name + ".png").use { BitmapFactory.decodeStream(it).asImageBitmap() }
    }
}

@Composable private fun Room(phase: Int, pose: String, play: (String) -> Unit) {
    val room = art("rooms")
    val sprite = art(pose)
    val motion = motions.getValue(pose)
    var frame by remember(pose) { mutableIntStateOf(0) }
    LaunchedEffect(pose) {
        while (true) {
            delay(motion.interval)
            if (frame == motion.frames - 1 && motion.next != null) {
                play(motion.next)
                break
            }
            frame = (frame + 1) % motion.frames
        }
    }
    val canPet = pose == "idle"
    Canvas(Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(22.dp))
        .semantics { contentDescription = "Pudge, " + motion.line }
        .clickable(enabled = canPet, role = Role.Button, onClickLabel = "Pet Pudge") { play("pet") }) {
        val side = size.width.roundToInt()
        drawImage(room, IntOffset(phase % 2 * 512, phase / 2 * 512), IntSize(512, 512),
            IntOffset.Zero, IntSize(side, side), filterQuality = FilterQuality.None)
        // Keep the feet on the same rug pixel across all poses.
        val scale = side / 512f
        drawImage(sprite, IntOffset(frame * 272, 0), IntSize(272, 208),
            IntOffset((86 * scale).roundToInt(), (185 * scale).roundToInt()),
            IntSize((340 * scale).roundToInt(), (260 * scale).roundToInt()),
            filterQuality = FilterQuality.None)
    }
    Text(motion.line, style = MaterialTheme.typography.titleMedium)
}

@Composable private fun Showcase() {
    var data by remember { mutableStateOf(Care()) }
    var phase by remember { mutableIntStateOf(0) }
    var pose by remember { mutableStateOf("idle") }
    var care by remember { mutableStateOf(false) }
    val scroll = rememberScrollState()
    LaunchedEffect(care) { scroll.scrollTo(0) }
    Column(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)
        .safeDrawingPadding().verticalScroll(scroll).padding(18.dp),
        horizontalAlignment = Alignment.CenterHorizontally) {
        Column(Modifier.widthIn(max = 440.dp).fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text("Pudge", Modifier.weight(1f), style = MaterialTheme.typography.headlineLarge)
                TextButton(onClick = {
                    data = Care()
                    pose = "idle"
                    phase = 0
                    care = false
                }) { Text("Reset demo") }
            }
            Text("Fictional day  •  On this screen only")
            TabRow(selectedTabIndex = if (care) 1 else 0) {
                Tab(!care, onClick = { care = false }, text = { Text("Room") })
                Tab(care, onClick = { care = true }, text = { Text("Care") })
            }
            if (care) {
                CarePanel(data) { data = it }
            } else {
                val resting = pose == "sleep" || pose == "tuck"
                Room(if (resting) 3 else phase, pose) { pose = it }
                Button(enabled = pose == "idle", onClick = { pose = "berry" },
                    modifier = Modifier.fillMaxWidth()) { Text("Share a berry tart") }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    OutlinedButton(enabled = pose == "idle" || pose == "sleep",
                        onClick = { pose = if (resting) "wake" else "tuck" }) {
                        Text(if (resting) "Wake" else "Sleep")
                    }
                    Spacer(Modifier.width(12.dp))
                    TextButton(enabled = !resting, onClick = { phase = (phase + 1) % 4 }) {
                        Text(phases[if (resting) 3 else phase] + "  →")
                    }
                }
                Text("Putting Pudge to bed leaves the Care timeline untouched.")
            }
        }
    }
}

@Composable private fun CarePanel(data: Care, update: (Care) -> Unit) {
    Text("Meals", style = MaterialTheme.typography.titleLarge)
    for (meal in listOf("Breakfast", "Lunch", "Dinner")) {
        Row(Modifier.fillMaxWidth().clickable(role = Role.Checkbox) { update(data.toggle(meal)) }
            .heightIn(min = 48.dp), verticalAlignment = Alignment.CenterVertically) {
            Checkbox(meal in data.meals, onCheckedChange = null)
            Text(meal, Modifier.padding(start = 12.dp))
        }
    }
    HorizontalDivider()
    Text("Last night", style = MaterialTheme.typography.titleLarge)
    Text("Bedtime " + clock(data.bedtime) + "  •  Estimate " + clock(data.estimate))
    Text(clock(data.shown), style = MaterialTheme.typography.headlineLarge)
    Text(if (data.edit == null) "Using the estimate" else "Using your correction")
    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        OutlinedButton(onClick = { update(data.adjust(-15)) }, enabled = data.shown > data.bedtime) { Text("−15 min") }
        OutlinedButton(onClick = { update(data.adjust(15)) }, enabled = data.shown < 1425) { Text("+15 min") }
    }
    Button(onClick = { update(data.laterSignal()) }, enabled = data.estimate != 1400) {
        Text("Simulate a later estimate")
    }
    TextButton(onClick = { update(data.useEstimate()) }, enabled = data.edit != null) { Text("Use estimate") }
    Text("Try correcting the time before the next estimate arrives. Your edit stays in place.")
}
