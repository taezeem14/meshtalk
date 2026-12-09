package dev.taezeem14.meshtalk

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class MeshBootReceiver : BroadcastReceiver() {
    override fun onReceive(
        context: Context?,
        intent: Intent?,
    ) {
        if (context == null || intent?.action != Intent.ACTION_BOOT_COMPLETED) {
            return
        }
        if (!PermissionHelper.isAutoStartOnBootEnabled(context)) {
            return
        }
        if (!PermissionHelper.hasRequiredTransportPermissions(context)) {
            Log.w(TAG, "Skipping boot auto-start: required transport permissions not granted.")
            return
        }
        try {
            MeshForegroundService.start(context, 0)
        } catch (_: SecurityException) {
            Log.w(TAG, "Boot auto-start blocked by SecurityException.")
        } catch (_: IllegalStateException) {
            Log.w(TAG, "Boot auto-start disallowed by background foreground-service restrictions.")
        }
    }

    companion object {
        private const val TAG = "MeshBootReceiver"
    }
}
