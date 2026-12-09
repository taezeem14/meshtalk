package dev.taezeem14.meshtalk

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.nearby.Nearby
import com.google.android.gms.nearby.connection.AdvertisingOptions
import com.google.android.gms.nearby.connection.ConnectionInfo
import com.google.android.gms.nearby.connection.ConnectionLifecycleCallback
import com.google.android.gms.nearby.connection.ConnectionResolution
import com.google.android.gms.nearby.connection.ConnectionsClient
import com.google.android.gms.nearby.connection.ConnectionsStatusCodes
import com.google.android.gms.nearby.connection.DiscoveredEndpointInfo
import com.google.android.gms.nearby.connection.DiscoveryOptions
import com.google.android.gms.nearby.connection.EndpointDiscoveryCallback
import com.google.android.gms.nearby.connection.Payload
import com.google.android.gms.nearby.connection.PayloadCallback
import com.google.android.gms.nearby.connection.PayloadTransferUpdate
import com.google.android.gms.nearby.connection.Strategy
import io.flutter.plugin.common.EventChannel

class NearbyBridge(
    context: Context,
    private val onPeerCountChanged: (Int) -> Unit,
) {
    enum class PowerMode(
        val wireName: String,
        val onDurationMs: Long,
        val offDurationMs: Long,
    ) {
        LOW("low", 15_000L, 45_000L),
        BALANCED("balanced", 25_000L, 15_000L),
        MAX_REACH("maxReach", 0L, 0L),
        ;

        companion object {
            fun fromWireName(raw: String?): PowerMode? = entries.firstOrNull { it.wireName == raw }
        }
    }

    sealed interface BridgeResult {
        data object Success : BridgeResult

        data class Failure(
            val code: String,
            val message: String,
        ) : BridgeResult
    }

    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())
    private var connectionsClient: ConnectionsClient? = null

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    private var isRunning = false
    private var isAdvertising = false
    private var isDiscovering = false
    private var powerMode = PowerMode.BALANCED
    private var localEndpointName = "MeshTalk"
    private var retryAttempt = 0

    private val connectedPeers = LinkedHashSet<String>()
    private val pendingConnections = LinkedHashSet<String>()
    private val discoveredPeers = LinkedHashMap<String, String>()

    private val pauseCycleRunnable =
        Runnable {
            pauseRadioCycle()
        }

    private val resumeCycleRunnable =
        Runnable {
            beginRadioCycle()
        }

    private val retryRadioRunnable =
        Runnable {
            if (!isRunning) return@Runnable
            startAdvertisingIfNeeded()
            startDiscoveryIfNeeded()
        }

    private val payloadCallback =
        object : PayloadCallback() {
            override fun onPayloadReceived(
                endpointId: String,
                payload: Payload,
            ) {
                if (payload.type != Payload.Type.BYTES) {
                    return
                }
                val bytes = payload.asBytes() ?: return
                if (bytes.isEmpty() || bytes.size > MAX_PAYLOAD_BYTES) {
                    return
                }
                emitEvent(
                    mapOf(
                        "type" to "bytesReceived",
                        "peerId" to endpointId,
                        "payload" to bytes,
                        "timestampMs" to System.currentTimeMillis(),
                    ),
                )
            }

            override fun onPayloadTransferUpdate(
                endpointId: String,
                update: PayloadTransferUpdate,
            ) {
                // BYTES payloads are delivered completely in onPayloadReceived.
            }
        }

    private val connectionLifecycleCallback =
        object : ConnectionLifecycleCallback() {
            override fun onConnectionInitiated(
                endpointId: String,
                connectionInfo: ConnectionInfo,
            ) {
                runOnMain {
                    val client = connectionsClient ?: return@runOnMain
                    if (isRunning && connectedPeers.size < MAX_CONNECTED_PEERS) {
                        pendingConnections.add(endpointId)
                        client
                            .acceptConnection(endpointId, payloadCallback)
                            .addOnFailureListener {
                                runOnMain {
                                    pendingConnections.remove(endpointId)
                                }
                            }
                    } else {
                        pendingConnections.remove(endpointId)
                        client.rejectConnection(endpointId)
                    }
                }
            }

            override fun onConnectionResult(
                endpointId: String,
                result: ConnectionResolution,
            ) {
                runOnMain {
                    pendingConnections.remove(endpointId)
                    when (val statusCode = result.status.statusCode) {
                        ConnectionsStatusCodes.STATUS_OK -> {
                            val atCapacity =
                                connectedPeers.size >= MAX_CONNECTED_PEERS &&
                                    !connectedPeers.contains(endpointId)
                            if (!isRunning || atCapacity) {
                                connectionsClient?.disconnectFromEndpoint(endpointId)
                                return@runOnMain
                            }
                            if (connectedPeers.add(endpointId)) {
                                onPeerCountChanged(connectedPeers.size)
                            }
                            emitEvent(
                                mapOf(
                                    "type" to "linkUp",
                                    "peerId" to endpointId,
                                    "timestampMs" to System.currentTimeMillis(),
                                ),
                            )
                        }
                        ConnectionsStatusCodes.STATUS_CONNECTION_REJECTED -> {
                            emitLinkDown(endpointId, "rejected")
                        }
                        else -> {
                            emitLinkDown(endpointId, "connection_error_$statusCode")
                        }
                    }
                }
            }

            override fun onDisconnected(endpointId: String) {
                runOnMain {
                    pendingConnections.remove(endpointId)
                    if (connectedPeers.remove(endpointId)) {
                        onPeerCountChanged(connectedPeers.size)
                    }
                    emitLinkDown(endpointId, "disconnected")
                }
            }
        }

    private val endpointDiscoveryCallback =
        object : EndpointDiscoveryCallback() {
            override fun onEndpointFound(
                endpointId: String,
                info: DiscoveredEndpointInfo,
            ) {
                runOnMain {
                    discoveredPeers[endpointId] = info.endpointName
                    emitEvent(
                        mapOf(
                            "type" to "peerDiscovered",
                            "peerId" to endpointId,
                            "endpointName" to info.endpointName,
                            "timestampMs" to System.currentTimeMillis(),
                        ),
                    )
                    maybeRequestConnection(endpointId)
                }
            }

            override fun onEndpointLost(endpointId: String) {
                runOnMain {
                    discoveredPeers.remove(endpointId)
                    emitEvent(
                        mapOf(
                            "type" to "peerLost",
                            "peerId" to endpointId,
                            "timestampMs" to System.currentTimeMillis(),
                        ),
                    )
                }
            }
        }

    fun attachEventSink(sink: EventChannel.EventSink?) {
        eventSink = sink
    }

    fun connectedPeerCount(): Int = connectedPeers.size

    fun start(
        mode: PowerMode,
        endpointName: String,
    ): BridgeResult {
        val playServices = PermissionHelper.checkPlayServices(appContext)
        if (playServices["available"] != true) {
            val detail =
                playServices["statusMessage"] as? String
                    ?: "Google Play Services is unavailable."
            emitHealthChanged("playServicesMissing", detail)
            return BridgeResult.Failure("PLAY_SERVICES_MISSING", detail)
        }

        if (!PermissionHelper.hasRequiredTransportPermissions(appContext)) {
            val detail = "Required Bluetooth or Nearby Wi-Fi permissions are missing."
            emitHealthChanged("permissionDenied", detail)
            return BridgeResult.Failure("PERMISSION_DENIED", detail)
        }

        if (!PermissionHelper.isBluetoothEnabled(appContext)) {
            val detail = "Bluetooth adapter is turned off."
            emitHealthChanged("bluetoothOff", detail)
            return BridgeResult.Failure("BLUETOOTH_OFF", detail)
        }

        powerMode = mode
        localEndpointName = endpointName.ifBlank { "MeshTalk" }
        isRunning = true
        retryAttempt = 0

        getOrCreateClient()
        beginRadioCycle()
        emitHealthChanged("running", null)
        return BridgeResult.Success
    }

    fun stop() {
        cancelScheduledTimers()
        val hadActiveState =
            isRunning || isAdvertising || isDiscovering || connectedPeers.isNotEmpty()
        isRunning = false
        retryAttempt = 0
        stopAdvertisingInternal()
        stopDiscoveryInternal()
        try {
            connectionsClient?.stopAllEndpoints()
        } catch (_: Exception) {
            Log.w(TAG, "Ignoring exception during stopAllEndpoints.")
        }
        pendingConnections.clear()
        discoveredPeers.clear()
        if (connectedPeers.isNotEmpty()) {
            connectedPeers.clear()
        }
        onPeerCountChanged(0)
        if (hadActiveState) {
            emitHealthChanged("stopped", null)
        }
    }

    fun setPowerMode(mode: PowerMode) {
        powerMode = mode
        if (!isRunning) return
        cancelScheduledTimers()
        beginRadioCycle()
    }

    fun sendBytes(
        peerId: String,
        payload: ByteArray,
        onComplete: (BridgeResult) -> Unit,
    ) {
        if (!isRunning) {
            onComplete(
                BridgeResult.Failure("TRANSPORT_NOT_RUNNING", "Transport is not running."),
            )
            return
        }
        if (peerId.isBlank()) {
            onComplete(
                BridgeResult.Failure("INVALID_ARGUMENT", "peerId must not be blank."),
            )
            return
        }
        if (payload.isEmpty() || payload.size > MAX_PAYLOAD_BYTES) {
            onComplete(
                BridgeResult.Failure(
                    "PAYLOAD_TOO_LARGE",
                    "Payload size outside allowed bounds (1..$MAX_PAYLOAD_BYTES bytes).",
                ),
            )
            return
        }
        if (!connectedPeers.contains(peerId)) {
            onComplete(
                BridgeResult.Failure("PEER_NOT_CONNECTED", "Target peer is not connected."),
            )
            return
        }
        val client = getOrCreateClient()
        client
            .sendPayload(peerId, Payload.fromBytes(payload))
            .addOnSuccessListener {
                onComplete(BridgeResult.Success)
            }.addOnFailureListener { exc ->
                val message = exc.message ?: "Failed to transmit payload."
                onComplete(BridgeResult.Failure("SEND_FAILED", message))
            }
    }

    fun disconnectPeer(peerId: String) {
        if (peerId.isBlank()) return
        connectionsClient?.disconnectFromEndpoint(peerId)
        pendingConnections.remove(peerId)
        if (connectedPeers.remove(peerId)) {
            onPeerCountChanged(connectedPeers.size)
            emitLinkDown(peerId, "local_disconnect")
        }
    }

    private fun getOrCreateClient(): ConnectionsClient {
        val existing = connectionsClient
        if (existing != null) return existing
        val created = Nearby.getConnectionsClient(appContext)
        connectionsClient = created
        return created
    }

    private fun beginRadioCycle() {
        if (!isRunning) return
        mainHandler.removeCallbacks(pauseCycleRunnable)
        mainHandler.removeCallbacks(resumeCycleRunnable)
        startAdvertisingIfNeeded()
        startDiscoveryIfNeeded()
        if (powerMode.onDurationMs > 0L) {
            mainHandler.postDelayed(pauseCycleRunnable, powerMode.onDurationMs)
        }
    }

    private fun pauseRadioCycle() {
        if (!isRunning) return
        mainHandler.removeCallbacks(retryRadioRunnable)
        stopAdvertisingInternal()
        stopDiscoveryInternal()
        if (powerMode.offDurationMs > 0L) {
            mainHandler.postDelayed(resumeCycleRunnable, powerMode.offDurationMs)
        }
    }

    private fun startAdvertisingIfNeeded() {
        if (!isRunning || isAdvertising) return
        val client = getOrCreateClient()
        val options = AdvertisingOptions.Builder().setStrategy(STRATEGY).build()
        try {
            client
                .startAdvertising(
                    localEndpointName,
                    SERVICE_ID,
                    connectionLifecycleCallback,
                    options,
                ).addOnSuccessListener {
                    runOnMain {
                        isAdvertising = true
                        if (isDiscovering) {
                            retryAttempt = 0
                        }
                    }
                }.addOnFailureListener { exc ->
                    runOnMain {
                        handleRadioFailure("advertising", exc)
                    }
                }
        } catch (_: SecurityException) {
            handleRevokedPermissions()
        }
    }

    private fun startDiscoveryIfNeeded() {
        if (!isRunning || isDiscovering) return
        val client = getOrCreateClient()
        val options = DiscoveryOptions.Builder().setStrategy(STRATEGY).build()
        try {
            client
                .startDiscovery(
                    SERVICE_ID,
                    endpointDiscoveryCallback,
                    options,
                ).addOnSuccessListener {
                    runOnMain {
                        isDiscovering = true
                        if (isAdvertising) {
                            retryAttempt = 0
                        }
                    }
                }.addOnFailureListener { exc ->
                    runOnMain {
                        handleRadioFailure("discovery", exc)
                    }
                }
        } catch (_: SecurityException) {
            handleRevokedPermissions()
        }
    }

    private fun stopAdvertisingInternal() {
        if (!isAdvertising) return
        isAdvertising = false
        try {
            connectionsClient?.stopAdvertising()
        } catch (_: Exception) {
            Log.w(TAG, "Ignoring exception during stopAdvertising.")
        }
    }

    private fun stopDiscoveryInternal() {
        if (!isDiscovering) return
        isDiscovering = false
        try {
            connectionsClient?.stopDiscovery()
        } catch (_: Exception) {
            Log.w(TAG, "Ignoring exception during stopDiscovery.")
        }
    }

    private fun maybeRequestConnection(endpointId: String) {
        if (!isRunning) return
        if (connectedPeers.contains(endpointId) || pendingConnections.contains(endpointId)) return
        if (connectedPeers.size + pendingConnections.size >= MAX_CONNECTED_PEERS) return
        val client = connectionsClient ?: return
        pendingConnections.add(endpointId)
        try {
            client
                .requestConnection(
                    localEndpointName,
                    endpointId,
                    connectionLifecycleCallback,
                ).addOnFailureListener {
                    runOnMain {
                        pendingConnections.remove(endpointId)
                    }
                }
        } catch (_: SecurityException) {
            pendingConnections.remove(endpointId)
            handleRevokedPermissions()
        }
    }

    private fun handleRadioFailure(
        phase: String,
        exc: Exception,
    ) {
        if (!isRunning) return
        if (exc is ApiException) {
            when (exc.statusCode) {
                ConnectionsStatusCodes.STATUS_ALREADY_ADVERTISING -> {
                    isAdvertising = true
                    return
                }
                ConnectionsStatusCodes.STATUS_ALREADY_DISCOVERING -> {
                    isDiscovering = true
                    return
                }
            }
        }
        if (!PermissionHelper.isBluetoothEnabled(appContext)) {
            emitHealthChanged("bluetoothOff", "Bluetooth radio is turned off.")
            return
        }
        Log.w(TAG, "Nearby $phase start failed; scheduling backoff retry.")
        scheduleRetry()
    }

    private fun handleRevokedPermissions() {
        cancelScheduledTimers()
        isRunning = false
        stopAdvertisingInternal()
        stopDiscoveryInternal()
        emitHealthChanged("permissionDenied", "Required nearby permissions were revoked.")
    }

    private fun scheduleRetry() {
        if (!isRunning) return
        val shift = retryAttempt.coerceAtMost(5)
        val delayMs = (INITIAL_RETRY_DELAY_MS shl shift).coerceAtMost(MAX_RETRY_DELAY_MS)
        retryAttempt += 1
        mainHandler.removeCallbacks(retryRadioRunnable)
        mainHandler.postDelayed(retryRadioRunnable, delayMs)
    }

    private fun cancelScheduledTimers() {
        mainHandler.removeCallbacks(pauseCycleRunnable)
        mainHandler.removeCallbacks(resumeCycleRunnable)
        mainHandler.removeCallbacks(retryRadioRunnable)
    }

    private fun emitLinkDown(
        peerId: String,
        reason: String,
    ) {
        emitEvent(
            mapOf(
                "type" to "linkDown",
                "peerId" to peerId,
                "reason" to reason,
                "timestampMs" to System.currentTimeMillis(),
            ),
        )
    }

    private fun emitHealthChanged(
        health: String,
        detail: String?,
    ) {
        val payload = LinkedHashMap<String, Any>()
        payload["type"] = "healthChanged"
        payload["health"] = health
        if (detail != null) {
            payload["detail"] = detail
        }
        payload["timestampMs"] = System.currentTimeMillis()
        emitEvent(payload)
    }

    private fun emitEvent(event: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(event)
        }
    }

    private fun runOnMain(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            mainHandler.post(block)
        }
    }

    companion object {
        private const val TAG = "NearbyBridge"
        const val SERVICE_ID = "dev.taezeem14.meshtalk.v1"
        val STRATEGY: Strategy = Strategy.P2P_CLUSTER
        const val MAX_CONNECTED_PEERS = 8
        const val MAX_PAYLOAD_BYTES = 16512
        private const val INITIAL_RETRY_DELAY_MS = 1_500L
        private const val MAX_RETRY_DELAY_MS = 30_000L
    }
}
