package ir.cafedate.cafe_date_mobile

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var locationRequest: DeviceLocationRequest? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.cafedate/location")
            .setMethodCallHandler { call, result ->
                if (call.method != "current") { result.notImplemented(); return@setMethodCallHandler }
                if (locationRequest != null) { result.error("busy", "در حال دریافت موقعیت", null); return@setMethodCallHandler }
                locationRequest = DeviceLocationRequest(this, result) { locationRequest = null }
                if (checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED &&
                    checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
                    requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), 410)
                } else locationRequest?.start()
            }
    }
    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 410) {
            if (results.any { it == PackageManager.PERMISSION_GRANTED }) locationRequest?.start()
            else locationRequest?.fail("دسترسی موقعیت داده نشد؛ می‌توانی نقطه را روی نقشه انتخاب کنی.")
        }
    }
    override fun onDestroy() { locationRequest?.fail("دریافت موقعیت متوقف شد."); super.onDestroy() }
}
