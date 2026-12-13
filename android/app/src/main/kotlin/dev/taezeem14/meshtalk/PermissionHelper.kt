package dev.taezeem14.meshtalk

import android.Manifest
import android.app.Activity
import android.bluetooth.BluetoothManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability

object PermissionHelper {
    const val PREFS_NAME = "meshtalk_transport_prefs"
    const val KEY_AUTO_START_ON_BOOT = "auto_start_on_boot"
    private const val KEY_PERMISSIONS_REQUESTED = "permissions_requested_once"

    fun requiredPermissions(sdkInt: Int = Build.VERSION.SDK_INT): List<String> =
        when {
            sdkInt >= Build.VERSION_CODES.TIRAMISU ->
                listOf(
                    Manifest.permission.BLUETOOTH_SCAN,
                    Manifest.permission.BLUETOOTH_ADVERTISE,
                    Manifest.permission.BLUETOOTH_CONNECT,
                    Manifest.permission.NEARBY_WIFI_DEVICES,
                )
            sdkInt >= Build.VERSION_CODES.S ->
                listOf(
                    Manifest.permission.BLUETOOTH_SCAN,
                    Manifest.permission.BLUETOOTH_ADVERTISE,
                    Manifest.permission.BLUETOOTH_CONNECT,
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                )
            else ->
                listOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                )
        }

    fun optionalPermissions(sdkInt: Int = Build.VERSION.SDK_INT): List<String> =
        if (sdkInt >= Build.VERSION_CODES.TIRAMISU) {
            listOf(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            emptyList()
        }

    fun hasRequiredTransportPermissions(context: Context): Boolean = missingRequiredPermissions(context).isEmpty()

    fun missingRequiredPermissions(
        context: Context,
        sdkInt: Int = Build.VERSION.SDK_INT,
    ): List<String> = requiredPermissions(sdkInt).filter { !isGranted(context, it) }

    fun permissionsToRequest(
        context: Context,
        sdkInt: Int = Build.VERSION.SDK_INT,
    ): List<String> {
        val missingRequired = missingRequiredPermissions(context, sdkInt)
        val requestedBefore = hasRequestedPermissionsBefore(context)
        if (requestedBefore && missingRequired.isEmpty()) {
            return emptyList()
        }
        val missingOptional = optionalPermissions(sdkInt).filter { !isGranted(context, it) }
        return if (requestedBefore) {
            missingRequired
        } else {
            (missingRequired + missingOptional).distinct()
        }
    }

    fun checkPermissions(
        context: Context,
        activity: Activity? = null,
    ): Map<String, Any> {
        val sdkInt = Build.VERSION.SDK_INT
        val missing = missingRequiredPermissions(context, sdkInt)
        val requestedBefore = hasRequestedPermissionsBefore(context)
        val permanentlyDenied =
            if (activity != null && requestedBefore) {
                missing.filter { permission ->
                    !ActivityCompat.shouldShowRequestPermissionRationale(activity, permission)
                }
            } else {
                emptyList()
            }
        val notificationsGranted =
            if (sdkInt >= Build.VERSION_CODES.TIRAMISU) {
                isGranted(context, Manifest.permission.POST_NOTIFICATIONS)
            } else {
                true
            }
        return mapOf(
            "granted" to missing.isEmpty(),
            "missing" to missing,
            "permanentlyDenied" to permanentlyDenied,
            "notificationsGranted" to notificationsGranted,
            "bluetoothEnabled" to isBluetoothEnabled(context),
            "locationEnabled" to isLocationEnabledIfRequired(context),
            "sdkInt" to sdkInt,
        )
    }

    fun isLocationEnabledIfRequired(
        context: Context,
        sdkInt: Int = Build.VERSION.SDK_INT,
    ): Boolean {
        if (sdkInt >= Build.VERSION_CODES.TIRAMISU) {
            return true
        }
        return try {
            val lm = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
            lm != null && LocationManagerCompat.isLocationEnabled(lm)
        } catch (_: Exception) {
            true
        }
    }

    fun isBluetoothEnabled(context: Context): Boolean =
        try {
            val manager =
                context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            manager?.adapter?.isEnabled == true
        } catch (_: SecurityException) {
            false
        }

    fun checkPlayServices(context: Context): Map<String, Any> {
        val api = GoogleApiAvailability.getInstance()
        val statusCode = api.isGooglePlayServicesAvailable(context)
        val available = statusCode == ConnectionResult.SUCCESS
        val statusMessage = api.getErrorString(statusCode)
        return mapOf(
            "available" to available,
            "statusCode" to statusCode,
            "statusMessage" to statusMessage,
        )
    }

    fun setAutoStartOnBoot(
        context: Context,
        enabled: Boolean,
    ) {
        prefs(context).edit().putBoolean(KEY_AUTO_START_ON_BOOT, enabled).apply()
    }

    fun isAutoStartOnBootEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_AUTO_START_ON_BOOT, false)

    fun markPermissionsRequested(context: Context) {
        prefs(context).edit().putBoolean(KEY_PERMISSIONS_REQUESTED, true).apply()
    }

    fun openBatteryOptimizationSettings(context: Context): Boolean {
        val intent =
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        return startSettingsIntent(context, intent) || openAppSettings(context)
    }

    fun openAppSettings(context: Context): Boolean {
        val uri = Uri.fromParts("package", context.packageName, null)
        val intent =
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        return startSettingsIntent(context, intent)
    }

    private fun isGranted(
        context: Context,
        permission: String,
    ): Boolean = ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED

    private fun hasRequestedPermissionsBefore(context: Context): Boolean = prefs(context).getBoolean(KEY_PERMISSIONS_REQUESTED, false)

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun startSettingsIntent(
        context: Context,
        intent: Intent,
    ): Boolean =
        try {
            context.startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
}
