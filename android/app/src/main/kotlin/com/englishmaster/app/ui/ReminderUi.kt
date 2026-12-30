package com.englishmaster.app.ui

import android.Manifest
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.platform.LocalContext
import com.englishmaster.app.Reminder
import com.englishmaster.app.data.Settings
import kotlinx.coroutines.launch

/** Включает напоминание; на Android 13+ сначала спрашивает разрешение на уведомления. */
class ReminderControl(private val apply: (Int) -> Unit) { internal var denied by mutableStateOf(false); fun set(minute: Int) = apply(minute)
    @Composable fun Message() { if (denied) Text("Уведомления запрещены. Разрешите их в настройках телефона.", color = MaterialTheme.colorScheme.error, style = MaterialTheme.typography.bodyMedium) } }

@Composable
fun rememberReminder(): ReminderControl {
    val c = LocalContainer.current; val ctx = LocalContext.current.applicationContext; var wanted by remember { mutableIntStateOf(-1) }; lateinit var control: ReminderControl
    fun save(m: Int) { c.scope.launch { c.settings.update { it.copy(remindAt = m) }; Reminder.schedule(ctx, m) } }
    val ask = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { ok -> control.denied = !ok; if (ok) save(wanted) }
    control = remember { ReminderControl { m -> if (m < 0 || Reminder.allowed(ctx)) { control.denied = false; save(m) } else { wanted = m; if (Build.VERSION.SDK_INT >= 33) ask.launch(Manifest.permission.POST_NOTIFICATIONS) } } }
    return control
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ReminderSettings(s: Settings) {
    val r = rememberReminder(); var pick by remember { mutableStateOf(false) }; val at = if (s.remindAt < 0) 19 * 60 else s.remindAt
    Row(verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) { Text("Напоминание"); Muted(if (s.remindAt < 0) "Выключено" else "Каждый день около %02d:%02d, если вы ещё не занимались".format(at / 60, at % 60)) }
        Switch(s.remindAt >= 0, { r.set(if (it) at else -1) })
    }
    r.Message(); if (s.remindAt >= 0) TextButton({ pick = true }) { Text("Изменить время") }
    if (pick) { val t = rememberTimePickerState(at / 60, at % 60, true); AlertDialog({ pick = false }, { TextButton({ pick = false; r.set(t.hour * 60 + t.minute) }) { Text("Сохранить") } }, dismissButton = { TextButton({ pick = false }) { Text("Отмена") } }, text = { TimeInput(t) }, title = { Text("Время напоминания") }) }
}
