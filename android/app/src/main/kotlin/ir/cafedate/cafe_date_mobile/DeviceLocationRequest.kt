package ir.cafedate.cafe_date_mobile

import android.app.Activity
import android.content.Context
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel

// One foreground request only; never tracks location in the background.
class DeviceLocationRequest(private val activity: Activity, private val result: MethodChannel.Result,
                            private val finished: () -> Unit) : LocationListener {
    private val manager = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private val handler = Handler(Looper.getMainLooper())
    private var done = false
    private val timeout = Runnable { fail("موقعیت دریافت نشد؛ GPS را روشن کن یا نقطه را روی نقشه انتخاب کن.") }
    @Suppress("MissingPermission", "DEPRECATION")
    fun start() {
        try {
            val providers = listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
                .filter { manager.isProviderEnabled(it) }
            if (providers.isEmpty()) { fail("مکان‌یابی گوشی خاموش است."); return }
            val recent = providers.mapNotNull { manager.getLastKnownLocation(it) }
                .filter { System.currentTimeMillis() - it.time in 0..60000 }
                .minByOrNull { it.accuracy }
            if (recent != null) { onLocationChanged(recent); return }
            handler.postDelayed(timeout, 20000)
            providers.forEach { manager.requestLocationUpdates(it, 0L, 0f, this, Looper.getMainLooper()) }
        } catch (_: SecurityException) { fail("اجازه دسترسی به موقعیت لازم است.") }
          catch (_: Exception) { fail("دریافت موقعیت ممکن نشد.") }
    }
    override fun onLocationChanged(location: Location) {
        if (done) return
        done = true; cleanup()
        result.success(mapOf("latitude" to location.latitude, "longitude" to location.longitude)); finished()
    }
    fun fail(message: String) {
        if (done) return
        done = true; cleanup(); result.error("location", message, null); finished()
    }
    private fun cleanup() { handler.removeCallbacks(timeout); manager.removeUpdates(this) }
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
    @Deprecated("Legacy callback") override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
}
