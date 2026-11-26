package fr.subrosa.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.SystemClock

/**
 * Alarms of Android behind the two delays that protect secrets: the removal of a copied secret
 * from the clipboard, and the lock of the vault left in the background.
 *
 * A timer of the process is not enough for them. Android freezes a process a few seconds after
 * it left the screen, and may kill it: the timer then fires late, or never. Its clock also stops
 * while the device sleeps. An alarm is kept by the system: it wakes the process, or starts it
 * again, and counts the time of the sleep.
 *
 * The alarms are inexact on purpose: an exact alarm needs a permission that Android reserves to
 * clocks and calendars. Android may deliver them a few minutes late; the timers of the process
 * stay in place and are on time whenever the process runs, the alarm is the safety net.
 */
object SecurityAlarms {
    /** The delay of a copied secret elapsed: the clipboard is emptied. */
    const val ACTION_CLEAR_CLIPBOARD = "fr.subrosa.app.action.CLEAR_CLIPBOARD"

    /** The delay of the background lock elapsed: the vault is locked. */
    const val ACTION_LOCK_VAULT = "fr.subrosa.app.action.LOCK_VAULT"

    /** Delivers [action] to [SecurityAlarmReceiver] after [delayMs]. Replaces the alarm of this action, if any. */
    fun schedule(context: Context, action: String, delayMs: Long) {
        val triggerAtMs = SystemClock.elapsedRealtime() + delayMs
        alarmManagerOf(context).setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            triggerAtMs,
            pendingIntentOf(context, action),
        )
    }

    /** Drops the alarm of [action], if any. */
    fun cancel(context: Context, action: String) {
        alarmManagerOf(context).cancel(pendingIntentOf(context, action))
    }

    private fun alarmManagerOf(context: Context): AlarmManager {
        return context.applicationContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    }

    /**
     * The intent names the receiver class: no other application can receive it, and the receiver
     * is not exported, so no other application can send it. Two actions give two distinct
     * pending intents: scheduling one alarm never replaces the other.
     */
    private fun pendingIntentOf(context: Context, action: String): PendingIntent {
        val intent = Intent(context.applicationContext, SecurityAlarmReceiver::class.java).setAction(action)
        return PendingIntent.getBroadcast(
            context.applicationContext,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
