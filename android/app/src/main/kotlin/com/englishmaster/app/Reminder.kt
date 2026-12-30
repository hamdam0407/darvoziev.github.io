package com.englishmaster.app

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.os.Build
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.first
import java.time.*

/** Ежедневное напоминание. Приходит, только если сегодня ещё не занимались. */
object Reminder {
    private const val CHANNEL = "study"
    private fun pending(ctx: Context) = PendingIntent.getBroadcast(ctx, 1, Intent(ctx, ReminderReceiver::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun allowed(ctx: Context) = Build.VERSION.SDK_INT < 33 || ctx.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    fun nextTime(minuteOfDay: Int, now: ZonedDateTime = ZonedDateTime.now()): ZonedDateTime {
        val t = now.toLocalDate().atTime(minuteOfDay / 60, minuteOfDay % 60).atZone(now.zone)
        return if (t.isAfter(now)) t else now.toLocalDate().plusDays(1).atTime(minuteOfDay / 60, minuteOfDay % 60).atZone(now.zone)
    }

    /** [minuteOfDay] < 0 выключает напоминание. */
    fun schedule(ctx: Context, minuteOfDay: Int) {
        val am = ctx.getSystemService(AlarmManager::class.java); am.cancel(pending(ctx))
        if (minuteOfDay < 0) return
        val at = nextTime(minuteOfDay).toInstant().toEpochMilli()
        // До Android 12 неточный будильник на сутки вперёд может опоздать на 18 часов, а точный не требует разрешения. С Android 12 задержка не больше часа.
        if (Build.VERSION.SDK_INT < 31) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(ctx)) else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(ctx))
    }

    /** Сработал будильник ([byAlarm]) или телефон перезагрузился: во втором случае только ставим будильник заново. */
    suspend fun fired(ctx: Context, c: Container, byAlarm: Boolean) {
        val s = c.settings.flow.first()
        if (byAlarm && s.remindAt >= 0) { val days = c.repo.activeDays(c.repo.dao.allActivity()); if (c.repo.today !in days) show(ctx, com.englishmaster.core.Streak.current(days, c.repo.today)) }
        schedule(ctx, s.remindAt)
    }

    fun show(ctx: Context, streak: Int) {
        if (!allowed(ctx)) return
        val nm = ctx.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CHANNEL, "Напоминания о занятиях", NotificationManager.IMPORTANCE_DEFAULT))
        val open = PendingIntent.getActivity(ctx, 0, Intent(ctx, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        nm.notify(1, Notification.Builder(ctx, CHANNEL).setSmallIcon(R.drawable.ic_notify).setContentTitle(if (streak > 1) "Серия: $streak дн. Продолжим?" else "Пора позаниматься английским")
            .setContentText("Один урок занимает около 5 минут.").setContentIntent(open).setAutoCancel(true).build())
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != null && intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val c = (ctx.applicationContext as App).container; val r = goAsync()
        c.scope.launch {
            try { Reminder.fired(ctx, c, byAlarm = intent.action == null) } finally { r.finish() }
        }
    }
}
