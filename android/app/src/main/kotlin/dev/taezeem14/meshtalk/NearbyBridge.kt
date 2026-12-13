package dev.taezeem14.meshtalk

import android.bluetooth.BluetoothAdapter
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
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
import kotlin.random.Random

class NearbyBridge(
    context: Context,
    private val onPeerCountChanged: (Int) -> Unit,
) {
    enum class PowerMode(
        val wireName: String,
        val discoveryOnMs: Long,
        val discoveryOffMs: Long,
        val keepAdvertisingContinuous: Boolean,
        val staleRefreshMs: Long,
    ) {
        LOW("low", 20_000L, 25_000L, false, 0L),
        BALANCED("balanced", 35_000L, 8_000L, true, 0L),
        MAX_REACH("maxReach", 0L, 0L, true, 45_000L),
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

    private var wantsRunning = false
    private var isRunning = false
    private var isAdvertising = false
    private var isDiscovering = false
    private var isStartingAdvertising = false
    private var isStartingDiscovery = false
    private var radioGeneration = 0L
    private var powerMode = PowerMode.BALANCED
    private var localEndpointName = "MeshTalk"
    private var retryAttempt = 0
    private var btReceiverRegistered = false

    private val connectedPeers = LinkedHashSet<String>()
    private val pendingConnections = LinkedHashMap<String, Long>()
    private val discoveredPeers = LinkedHashMap<String, String>()
    private val peerRetryCounts = LinkedHashMap<String, Int>()
    private val peerConnectRunnables = LinkedHashMap<String, Runnable>()

    private val bluetoothStateReceiver =
        object : BroadcastReceiver() {
            override fun onReceive(
                context: Context?,
                intent: Intent?,
            ) {
                if (intent?.action != BluetoothAdapter.ACTION_STATE_CHANGED) return
                val state =
                    intent.getIntExtra(
                        BluetoothAdapter.EXTRA_STATE,
                        BluetoothAdapter.ERROR,
                    )
                runOnMain {
                    when (state) {
                        BluetoothAdapter.STATE_ON -> {
                            if (wantsRunning && !isRunning) {
                                Log.i(TAG, "Bluetooth re-enabled; automatically resuming mesh radio.")
                                resumeAfterBluetoothReady()
                            } else if (isRunning) {
                                forceRediscover()
                            }
                        }
                        BluetoothAdapter.STATE_OFF, BluetoothAdapter.STATE_TURNING_OFF -> {
                            if (isRunning) {
                                isRunning = false
                                radioGeneration++
                                cancelScheduledTimers()
                                stopAdvertisingInternal()
                                stopDiscoveryInternal()
                                emitHealthChanged("bluetoothOff", "Bluetooth radio is turned off.")
                            }
                        }
                    }
                }
            }
        }

    private val pauseCycleRunnable =
        Runnable {
            pauseRadioCycle()
        }

    private val resumeCycleRunnable =
        Runnable {
            beginRadioCycle()
        }

    private val staleRefreshRunnable =
        Runnable {
            if (!isRunning) return@Runnable
            if (connectedPeers.isEmpty()) {
                Log.i(TAG, "Refreshing Nearby discovery to prevent OEM BLE scan throttling.")
                refreshDiscoveryOnly()
            }
            scheduleStaleRefreshIfNeeded()
        }

    private val pendingWatchdogRunnable: Runnable =
        object : Runnable {
            override fun run() {
                if (!isRunning) return
                expireStalePendingConnections()
                mainHandler.postDelayed(this, PENDING_WATCHDOG_INTERVAL_MS)
            }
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
                    // Remote peer initiated first — cancel any deferred fallback initiation.
                    cancelPeerConnectRunnable(endpointId)
                    if (isRunning &&
                        (connectedPeers.contains(endpointId) || connectedPeers.size < MAX_CONNECTED_PEERS)
                    ) {
                        pendingConnections[endpointId] = System.currentTimeMillis()
                        client
                            .acceptConnection(endpointId, payloadCallback)
                            .addOnFailureListener {
                                runOnMain {
                                    pendingConnections.remove(endpointId)
                                    schedulePeerReconnectIfDiscovered(endpointId)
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
                    cancelPeerConnectRunnable(endpointId)
                    when (val statusCode = result.status.statusCode) {
                        ConnectionsStatusCodes.STATUS_OK -> {
                            peerRetryCounts.remove(endpointId)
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
                            Log.w(TAG, "Connection to $endpointId failed with status=$statusCode")
                            emitLinkDown(endpointId, "connection_error_$statusCode")
                            schedulePeerReconnectIfDiscovered(endpointId)
                        }
                    }
                }
            }

            override fun onDisconnected(endpointId: String) {
                runOnMain {
                    pendingConnections.remove(endpointId)
                    cancelPeerConnectRunnable(endpointId)
                    if (connectedPeers.remove(endpointId)) {
                        onPeerCountChanged(connectedPeers.size)
                    }
                    emitLinkDown(endpointId, "disconnected")
                    schedulePeerReconnectIfDiscovered(endpointId)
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
                    peerRetryCounts.remove(endpointId)
                    emitEvent(
                        mapOf(
                            "type" to "peerDiscovered",
                            "peerId" to endpointId,
                            "endpointName" to info.endpointName,
                            "timestampMs" to System.currentTimeMillis(),
                        ),
                    )
                    scheduleTieBrokenConnection(endpointId, info.endpointName)
                }
            }

            override fun onEndpointLost(endpointId: String) {
                runOnMain {
                    discoveredPeers.remove(endpointId)
                    peerRetryCounts.remove(endpointId)
                    cancelPeerConnectRunnable(endpointId)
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
        powerMode = mode
        localEndpointName = endpointName.ifBlank { "MeshTalk" }
        ensureBluetoothReceiverRegistered()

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

        wantsRunning = true
        if (!PermissionHelper.isBluetoothEnabled(appContext)) {
            val detail = "Bluetooth adapter is turned off."
            emitHealthChanged("bluetoothOff", detail)
            return BridgeResult.Failure("BLUETOOTH_OFF", detail)
        }

        isRunning = true
        retryAttempt = 0
        radioGeneration++

        getOrCreateClient()
        beginRadioCycle()
        startPendingWatchdog()
        emitHealthChanged("running", null)
        return BridgeResult.Success
    }

    fun stop() {
        wantsRunning = false
        cancelScheduledTimers()
        cancelAllPeerConnectRunnables()
        val hadActiveState =
            isRunning || isAdvertising || isDiscovering || connectedPeers.isNotEmpty()
        isRunning = false
        retryAttempt = 0
        radioGeneration++
        stopAdvertisingInternal()
        stopDiscoveryInternal()
        try {
            connectionsClient?.stopAllEndpoints()
        } catch (_: Exception) {
            Log.w(TAG, "Ignoring exception during stopAllEndpoints.")
        }
        pendingConnections.clear()
        discoveredPeers.clear()
        peerRetryCounts.clear()
        if (connectedPeers.isNotEmpty()) {
            connectedPeers.clear()
        }
        onPeerCountChanged(0)
        if (hadActiveState) {
            emitHealthChanged("stopped", null)
        }
    }

    fun dispose() {
        stop()
        unregisterBluetoothReceiver()
    }

    fun setPowerMode(mode: PowerMode) {
        if (powerMode == mode && isRunning) return
        powerMode = mode
        if (!isRunning) return
        cancelScheduledTimers()
        beginRadioCycle()
    }

    /**
     * Forces a fresh discovery sweep and retries connecting to any discovered
     * peers that are not currently connected. Safe to invoke from the UI's
     * Sync / Rescan button or when returning to the foreground.
     */
    fun forceRediscover(): BridgeResult {
        if (!isRunning) {
            return if (wantsRunning) {
                start(powerMode, localEndpointName)
            } else {
                BridgeResult.Failure("TRANSPORT_NOT_RUNNING", "Transport is not running.")
            }
        }
        peerRetryCounts.clear()
        expireStalePendingConnections(forceAll = true)
        refreshDiscoveryOnly()
        startAdvertisingIfNeeded()
        for ((peerId, peerName) in discoveredPeers.toMap()) {
            if (!connectedPeers.contains(peerId)) {
                scheduleTieBrokenConnection(peerId, peerName)
            }
        }
        return BridgeResult.Success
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
        cancelPeerConnectRunnable(peerId)
        if (connectedPeers.remove(peerId)) {
            onPeerCountChanged(connectedPeers.size)
            emitLinkDown(peerId, "local_disconnect")
        }
    }

    private fun resumeAfterBluetoothReady() {
        if (!PermissionHelper.hasRequiredTransportPermissions(appContext)) return
        if (!PermissionHelper.isBluetoothEnabled(appContext)) return
        isRunning = true
        retryAttempt = 0
        radioGeneration++
        getOrCreateClient()
        beginRadioCycle()
        startPendingWatchdog()
        emitHealthChanged("running", null)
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
        mainHandler.removeCallbacks(staleRefreshRunnable)
        startAdvertisingIfNeeded()
        startDiscoveryIfNeeded()
        if (powerMode.discoveryOnMs > 0L) {
            val jitter = Random.nextLong(-CYCLE_JITTER_MS, CYCLE_JITTER_MS + 1)
            val delay = (powerMode.discoveryOnMs + jitter).coerceAtLeast(10_000L)
            mainHandler.postDelayed(pauseCycleRunnable, delay)
        } else {
            scheduleStaleRefreshIfNeeded()
        }
    }

    private fun pauseRadioCycle() {
        if (!isRunning) return
        mainHandler.removeCallbacks(retryRadioRunnable)
        if (!powerMode.keepAdvertisingContinuous) {
            stopAdvertisingInternal()
        }
        stopDiscoveryInternal()
        if (powerMode.discoveryOffMs > 0L) {
            val jitter = Random.nextLong(-CYCLE_JITTER_MS, CYCLE_JITTER_MS + 1)
            val delay = (powerMode.discoveryOffMs + jitter).coerceAtLeast(3_000L)
            mainHandler.postDelayed(resumeCycleRunnable, delay)
        }
    }

    private fun refreshDiscoveryOnly() {
        if (!isRunning) return
        radioGeneration++
        stopDiscoveryInternal()
        mainHandler.postDelayed(
            {
                if (isRunning) {
                    startDiscoveryIfNeeded()
                }
            },
            350L,
        )
    }

    private fun scheduleStaleRefreshIfNeeded() {
        mainHandler.removeCallbacks(staleRefreshRunnable)
        if (isRunning && powerMode.staleRefreshMs > 0L) {
            mainHandler.postDelayed(staleRefreshRunnable, powerMode.staleRefreshMs)
        }
    }

    private fun startPendingWatchdog() {
        mainHandler.removeCallbacks(pendingWatchdogRunnable)
        mainHandler.postDelayed(pendingWatchdogRunnable, PENDING_WATCHDOG_INTERVAL_MS)
    }

    private fun expireStalePendingConnections(forceAll: Boolean = false) {
        val now = System.currentTimeMillis()
        val expired =
            pendingConnections.entries
                .filter { forceAll || (now - it.value) >= PENDING_TIMEOUT_MS }
                .map { it.key }
        for (peerId in expired) {
            pendingConnections.remove(peerId)
            if (!connectedPeers.contains(peerId)) {
                try {
                    connectionsClient?.disconnectFromEndpoint(peerId)
                } catch (_: Exception) {
                    // Best-effort cleanup of hung connection attempt.
                }
                schedulePeerReconnectIfDiscovered(peerId)
            }
        }
    }

    private fun startAdvertisingIfNeeded() {
        if (!isRunning || isAdvertising || isStartingAdvertising) return
        val client = getOrCreateClient()
        val generation = radioGeneration
        isStartingAdvertising = true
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
                        isStartingAdvertising = false
                        if (!isRunning || generation != radioGeneration) return@runOnMain
                        isAdvertising = true
                        if (isDiscovering) {
                            retryAttempt = 0
                        }
                    }
                }.addOnFailureListener { exc ->
                    runOnMain {
                        isStartingAdvertising = false
                        if (!isRunning || generation != radioGeneration) return@runOnMain
                        handleRadioFailure("advertising", exc)
                    }
                }
        } catch (_: SecurityException) {
            isStartingAdvertising = false
            handleRevokedPermissions()
        }
    }

    private fun startDiscoveryIfNeeded() {
        if (!isRunning || isDiscovering || isStartingDiscovery) return
        val client = getOrCreateClient()
        val generation = radioGeneration
        isStartingDiscovery = true
        val options = DiscoveryOptions.Builder().setStrategy(STRATEGY).build()
        try {
            client
                .startDiscovery(
                    SERVICE_ID,
                    endpointDiscoveryCallback,
                    options,
                ).addOnSuccessListener {
                    runOnMain {
                        isStartingDiscovery = false
                        if (!isRunning || generation != radioGeneration) return@runOnMain
                        isDiscovering = true
                        if (isAdvertising) {
                            retryAttempt = 0
                        }
                    }
                }.addOnFailureListener { exc ->
                    runOnMain {
                        isStartingDiscovery = false
                        if (!isRunning || generation != radioGeneration) return@runOnMain
                        handleRadioFailure("discovery", exc)
                    }
                }
        } catch (_: SecurityException) {
            isStartingDiscovery = false
            handleRevokedPermissions()
        }
    }

    private fun stopAdvertisingInternal() {
        isAdvertising = false
        isStartingAdvertising = false
        try {
            connectionsClient?.stopAdvertising()
        } catch (_: Exception) {
            Log.w(TAG, "Ignoring exception during stopAdvertising.")
        }
    }

    private fun stopDiscoveryInternal() {
        isDiscovering = false
        isStartingDiscovery = false
        try {
            connectionsClient?.stopDiscovery()
        } catch (_: Exception) {
            Log.w(TAG, "Ignoring exception during stopDiscovery.")
        }
    }

    /**
     * Deterministic lexical tie-breaker eliminates simultaneous mutual
     * `requestConnection()` collisions in Nearby Connections P2P_CLUSTER:
     * - Lexicographically smaller endpoint initiates immediately.
     * - Larger endpoint waits a short fallback window (2.2s) in case the
     *   remote phone hasn't discovered us yet (asymmetric BLE scan).
     */
    private fun scheduleTieBrokenConnection(
        endpointId: String,
        remoteEndpointName: String,
    ) {
        if (!isRunning) return
        if (connectedPeers.contains(endpointId) || pendingConnections.containsKey(endpointId)) return
        val cmp = localEndpointName.compareTo(remoteEndpointName)
        val shouldInitiateImmediately =
            cmp < 0 || (cmp == 0 && localEndpointName.hashCode() <= endpointId.hashCode())
        if (shouldInitiateImmediately) {
            maybeRequestConnection(endpointId)
        } else {
            cancelPeerConnectRunnable(endpointId)
            val fallback =
                Runnable {
                    peerConnectRunnables.remove(endpointId)
                    if (isRunning && discoveredPeers.containsKey(endpointId)) {
                        maybeRequestConnection(endpointId)
                    }
                }
            peerConnectRunnables[endpointId] = fallback
            mainHandler.postDelayed(fallback, TIE_BREAKER_FALLBACK_MS)
        }
    }

    private fun schedulePeerReconnectIfDiscovered(endpointId: String) {
        if (!isRunning || !discoveredPeers.containsKey(endpointId)) return
        if (connectedPeers.contains(endpointId) || pendingConnections.containsKey(endpointId)) return
        val attempts = peerRetryCounts[endpointId] ?: 0
        if (attempts >= MAX_PEER_RECONNECT_ATTEMPTS) return
        peerRetryCounts[endpointId] = attempts + 1
        val baseDelay = (PEER_RETRY_BASE_MS shl attempts).coerceAtMost(PEER_RETRY_MAX_MS)
        val jitter = Random.nextLong(250L, 900L)
        cancelPeerConnectRunnable(endpointId)
        val retry =
            Runnable {
                peerConnectRunnables.remove(endpointId)
                if (isRunning && discoveredPeers.containsKey(endpointId)) {
                    maybeRequestConnection(endpointId)
                }
            }
        peerConnectRunnables[endpointId] = retry
        mainHandler.postDelayed(retry, baseDelay + jitter)
    }

    private fun maybeRequestConnection(endpointId: String) {
        if (!isRunning) return
        if (connectedPeers.contains(endpointId) || pendingConnections.containsKey(endpointId)) return
        if (connectedPeers.size + pendingConnections.size >= MAX_CONNECTED_PEERS) return
        val client = connectionsClient ?: return
        pendingConnections[endpointId] = System.currentTimeMillis()
        try {
            client
                .requestConnection(
                    localEndpointName,
                    endpointId,
                    connectionLifecycleCallback,
                ).addOnFailureListener { exc ->
                    runOnMain {
                        pendingConnections.remove(endpointId)
                        if (exc is ApiException &&
                            exc.statusCode == ConnectionsStatusCodes.STATUS_ALREADY_CONNECTED_TO_ENDPOINT
                        ) {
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
                            return@runOnMain
                        }
                        schedulePeerReconnectIfDiscovered(endpointId)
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
            isRunning = false
            emitHealthChanged("bluetoothOff", "Bluetooth radio is turned off.")
            return
        }
        Log.w(TAG, "Nearby $phase start failed; scheduling backoff retry.")
        scheduleRetry()
    }

    private fun handleRevokedPermissions() {
        wantsRunning = false
        cancelScheduledTimers()
        cancelAllPeerConnectRunnables()
        isRunning = false
        radioGeneration++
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
        mainHandler.removeCallbacks(staleRefreshRunnable)
        mainHandler.removeCallbacks(pendingWatchdogRunnable)
    }

    private fun cancelPeerConnectRunnable(endpointId: String) {
        val existing = peerConnectRunnables.remove(endpointId) ?: return
        mainHandler.removeCallbacks(existing)
    }

    private fun cancelAllPeerConnectRunnables() {
        for (runnable in peerConnectRunnables.values) {
            mainHandler.removeCallbacks(runnable)
        }
        peerConnectRunnables.clear()
    }

    private fun ensureBluetoothReceiverRegistered() {
        if (btReceiverRegistered) return
        try {
            appContext.registerReceiver(
                bluetoothStateReceiver,
                IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED),
            )
            btReceiverRegistered = true
        } catch (_: Exception) {
            Log.w(TAG, "Could not register Bluetooth state receiver.")
        }
    }

    private fun unregisterBluetoothReceiver() {
        if (!btReceiverRegistered) return
        btReceiverRegistered = false
        try {
            appContext.unregisterReceiver(bluetoothStateReceiver)
        } catch (_: Exception) {
            // Already unregistered.
        }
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
        private const val CYCLE_JITTER_MS = 2_000L
        private const val TIE_BREAKER_FALLBACK_MS = 2_200L
        private const val PENDING_TIMEOUT_MS = 12_000L
        private const val PENDING_WATCHDOG_INTERVAL_MS = 5_000L
        private const val PEER_RETRY_BASE_MS = 1_500L
        private const val PEER_RETRY_MAX_MS = 8_000L
        private const val MAX_PEER_RECONNECT_ATTEMPTS = 4
    }
}
