package fr.subrosa.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper

/**
 * Receives the alarms of [SecurityAlarms], in the process Android woke up or started for them.
 * Not exported: only the alarms of SubRosa reach it.
 */
class SecurityAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            SecurityAlarms.ACTION_CLEAR_CLIPBOARD -> PlatformChannel.clearClipboardNow(context)
            SecurityAlarms.ACTION_LOCK_VAULT -> lockVaults()
        }
    }

    /**
     * The vault is locked by Dart, asynchronously: the broadcast stays pending until every window
     * answered, otherwise Android could freeze the process again before the secrets are wiped.
     * A window that never answers must not hold the broadcast: it is released after a few seconds.
     */
    private fun lockVaults() {
        val pendingBroadcast = goAsync()
        var isReleased = false
        val releaseOnce = Runnable {
            if (!isReleased) {
                isReleased = true
                pendingBroadcast.finish()
            }
        }

        Handler(Looper.getMainLooper()).postDelayed(releaseOnce, MAX_LOCK_DURATION_MS)
        PlatformChannel.lockVaults { releaseOnce.run() }
    }

    private companion object {
        /** Well under the time Android gives to a receiver before it reports the application as frozen. */
        const val MAX_LOCK_DURATION_MS = 5_000L
    }
}
