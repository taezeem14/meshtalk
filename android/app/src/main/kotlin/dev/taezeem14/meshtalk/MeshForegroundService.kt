package dev.taezeem14.meshtalk

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

class MeshForegroundService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        if (intent?.action == ACTION_STOP) {
            isRunning = false
            ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val peerCount = (intent?.getIntExtra(EXTRA_PEER_COUNT, 0) ?: 0).coerceAtLeast(0)
        ensureNotificationChannel(this)
        val notification = buildNotification(this, peerCount)
        val serviceType =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
            } else {
                0
            }

        return try {
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                notification,
                serviceType,
            )
            isRunning = true
            START_STICKY
        } catch (_: SecurityException) {
            Log.w(TAG, "Cannot start connectedDevice foreground service: missing permissions.")
            isRunning = false
            stopSelf()
            START_NOT_STICKY
        } catch (_: IllegalStateException) {
            Log.w(TAG, "Foreground service start disallowed in current application state.")
            isRunning = false
            stopSelf()
            START_NOT_STICKY
        }
    }

    override fun onDestroy() {
        isRunning = false
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }

    companion object {
        private const val TAG = "MeshForegroundService"
        const val CHANNEL_ID = "meshtalk_mesh_service"
        private const val CHANNEL_NAME = "MeshTalk Mesh Service"
        private const val NOTIFICATION_ID = 4101
        private const val ACTION_START = "dev.taezeem14.meshtalk.action.START_MESH_SERVICE"
        private const val ACTION_STOP = "dev.taezeem14.meshtalk.action.STOP_MESH_SERVICE"
        private const val EXTRA_PEER_COUNT = "peer_count"

        @Volatile
        private var isRunning: Boolean = false

        fun start(
            context: Context,
            peerCount: Int = 0,
        ): Boolean {
            val appContext = context.applicationContext
            val intent =
                Intent(appContext, MeshForegroundService::class.java).apply {
                    action = ACTION_START
                    putExtra(EXTRA_PEER_COUNT, peerCount.coerceAtLeast(0))
                }
            return try {
                ContextCompat.startForegroundService(appContext, intent)
                true
            } catch (_: SecurityException) {
                Log.w(TAG, "SecurityException starting MeshForegroundService.")
                false
            } catch (_: IllegalStateException) {
                Log.w(TAG, "IllegalStateException starting MeshForegroundService.")
                false
            }
        }

        fun updatePeerCount(
            context: Context,
            peerCount: Int,
        ) {
            if (!isRunning) return
            val appContext = context.applicationContext
            val manager =
                appContext.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
            try {
                ensureNotificationChannel(appContext)
                manager.notify(
                    NOTIFICATION_ID,
                    buildNotification(appContext, peerCount.coerceAtLeast(0)),
                )
            } catch (_: SecurityException) {
                Log.w(TAG, "Unable to update mesh notification without notification permission.")
            }
        }

        fun stop(context: Context) {
            isRunning = false
            val appContext = context.applicationContext
            appContext.stopService(Intent(appContext, MeshForegroundService::class.java))
        }

        private fun ensureNotificationChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
            val channel =
                NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Keeps offline peer-to-peer mesh messaging active."
                    setSound(null, null)
                    enableVibration(false)
                    enableLights(false)
                    setShowBadge(false)
                }
            manager.createNotificationChannel(channel)
        }

        private fun buildNotification(
            context: Context,
            peerCount: Int,
        ): Notification {
            val launchIntent =
                Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
            val pendingIntent =
                PendingIntent.getActivity(
                    context,
                    0,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            val contentText =
                if (peerCount <= 0) {
                    "Mesh active: scanning for peers"
                } else {
                    "Mesh active: $peerCount peers nearby"
                }
            return NotificationCompat
                .Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_launcher_foreground)
                .setContentTitle("MeshTalk")
                .setContentText(contentText)
                .setContentIntent(pendingIntent)
                .setOngoing(true)
                .setSilent(true)
                .setOnlyAlertOnce(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_SERVICE)
                .build()
        }
    }
}
