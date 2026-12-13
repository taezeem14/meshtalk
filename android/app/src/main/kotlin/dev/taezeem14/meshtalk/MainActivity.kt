package dev.taezeem14.meshtalk

import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var nearbyBridge: NearbyBridge? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val bridge =
            NearbyBridge(applicationContext) { peerCount ->
                MeshForegroundService.updatePeerCount(applicationContext, peerCount)
            }
        nearbyBridge = bridge

        eventChannel =
            EventChannel(messenger, EVENT_CHANNEL_NAME).apply {
                setStreamHandler(
                    object : EventChannel.StreamHandler {
                        override fun onListen(
                            arguments: Any?,
                            events: EventChannel.EventSink?,
                        ) {
                            bridge.attachEventSink(events)
                        }

                        override fun onCancel(arguments: Any?) {
                            bridge.attachEventSink(null)
                        }
                    },
                )
            }

        methodChannel =
            MethodChannel(messenger, METHOD_CHANNEL_NAME).apply {
                setMethodCallHandler { call, result ->
                    handleMethodCall(call, result)
                }
            }
    }

    private fun handleMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "start" -> handleStart(call, result)
            "stop" -> handleStop(result)
            "setPowerMode" -> handleSetPowerMode(call, result)
            "forceRediscover" -> handleForceRediscover(result)
            "sendBytes" -> handleSendBytes(call, result)
            "disconnectPeer" -> handleDisconnectPeer(call, result)
            "checkPermissions" -> {
                result.success(PermissionHelper.checkPermissions(this, this))
            }
            "requestPermissions" -> handleRequestPermissions(result)
            "checkPlayServices" -> {
                result.success(PermissionHelper.checkPlayServices(this))
            }
            "setAutoStartOnBoot" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                PermissionHelper.setAutoStartOnBoot(this, enabled)
                result.success(true)
            }
            "openBatteryOptimizationSettings" -> {
                result.success(PermissionHelper.openBatteryOptimizationSettings(this))
            }
            "openAppSettings" -> {
                result.success(PermissionHelper.openAppSettings(this))
            }
            else -> result.notImplemented()
        }
    }

    private fun handleStart(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val bridge = nearbyBridge
        if (bridge == null) {
            result.error("NOT_INITIALIZED", "Nearby bridge is not initialized.", null)
            return
        }
        val mode =
            NearbyBridge.PowerMode.fromWireName(call.argument<String>("powerMode"))
                ?: NearbyBridge.PowerMode.BALANCED
        val endpointName = call.argument<String>("localEndpointName") ?: ""
        if (endpointName.isBlank()) {
            result.error("INVALID_ARGUMENT", "localEndpointName must not be blank.", null)
            return
        }
        when (val startResult = bridge.start(mode, endpointName)) {
            is NearbyBridge.BridgeResult.Success -> {
                MeshForegroundService.start(applicationContext, bridge.connectedPeerCount())
                result.success(true)
            }
            is NearbyBridge.BridgeResult.Failure -> {
                result.error(startResult.code, startResult.message, null)
            }
        }
    }

    private fun handleStop(result: MethodChannel.Result) {
        nearbyBridge?.stop()
        MeshForegroundService.stop(applicationContext)
        result.success(null)
    }

    private fun handleSetPowerMode(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val mode = NearbyBridge.PowerMode.fromWireName(call.argument<String>("powerMode"))
        if (mode == null) {
            result.error("INVALID_ARGUMENT", "Invalid powerMode value.", null)
            return
        }
        nearbyBridge?.setPowerMode(mode)
        result.success(true)
    }

    private fun handleForceRediscover(result: MethodChannel.Result) {
        val bridge = nearbyBridge
        if (bridge == null) {
            result.error("NOT_INITIALIZED", "Nearby bridge is not initialized.", null)
            return
        }
        when (val res = bridge.forceRediscover()) {
            is NearbyBridge.BridgeResult.Success -> result.success(true)
            is NearbyBridge.BridgeResult.Failure -> {
                result.error(res.code, res.message, null)
            }
        }
    }

    private fun handleSendBytes(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val bridge = nearbyBridge
        if (bridge == null) {
            result.error("NOT_INITIALIZED", "Nearby bridge is not initialized.", null)
            return
        }
        val peerId = call.argument<String>("peerId")
        val payload = call.argument<ByteArray>("payload")
        if (peerId.isNullOrBlank() || payload == null) {
            result.error("INVALID_ARGUMENT", "peerId and payload are required.", null)
            return
        }
        if (payload.isEmpty() || payload.size > NearbyBridge.MAX_PAYLOAD_BYTES) {
            result.error(
                "PAYLOAD_TOO_LARGE",
                "Payload size outside allowed bounds (1..${NearbyBridge.MAX_PAYLOAD_BYTES} bytes).",
                null,
            )
            return
        }
        bridge.sendBytes(peerId, payload) { sendResult ->
            when (sendResult) {
                is NearbyBridge.BridgeResult.Success -> result.success(true)
                is NearbyBridge.BridgeResult.Failure -> {
                    result.error(sendResult.code, sendResult.message, null)
                }
            }
        }
    }

    private fun handleDisconnectPeer(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val peerId = call.argument<String>("peerId")
        if (!peerId.isNullOrBlank()) {
            nearbyBridge?.disconnectPeer(peerId)
        }
        result.success(null)
    }

    private fun handleRequestPermissions(result: MethodChannel.Result) {
        if (pendingPermissionResult != null) {
            result.error(
                "PERMISSION_REQUEST_IN_PROGRESS",
                "A permission request is already in progress.",
                null,
            )
            return
        }
        val toRequest = PermissionHelper.permissionsToRequest(this)
        if (toRequest.isEmpty()) {
            result.success(PermissionHelper.checkPermissions(this, this))
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            toRequest.toTypedArray(),
            PERMISSION_REQUEST_CODE,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != PERMISSION_REQUEST_CODE) {
            return
        }
        val pending = pendingPermissionResult ?: return
        pendingPermissionResult = null
        PermissionHelper.markPermissionsRequested(this)
        pending.success(PermissionHelper.checkPermissions(this, this))
    }

    override fun onDestroy() {
        pendingPermissionResult = null
        nearbyBridge?.dispose()
        nearbyBridge?.attachEventSink(null)
        nearbyBridge = null
        MeshForegroundService.stop(applicationContext)
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
        eventChannel?.setStreamHandler(null)
        eventChannel = null
        super.onDestroy()
    }

    companion object {
        const val METHOD_CHANNEL_NAME = "dev.taezeem14.meshtalk/transport"
        const val EVENT_CHANNEL_NAME = "dev.taezeem14.meshtalk/transport_events"
        private const val PERMISSION_REQUEST_CODE = 4102
    }
}
