package app.maodak.ma_odak

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Flutter'ın tek başına yapamadığı Android özellikleri (kanal: "ma/sistem"):
//  - kilitUstunde: masa modunda uygulama kilit ekranının üstünde, kilidi açmadan görünür
//  - rahatsizEtme: odak oturumunda Rahatsız Etme'yi açar/kapatır (kullanıcı izin verdiyse)
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ma/sistem").setMethodCallHandler { call, result ->
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            when (call.method) {
                "kilitUstunde" -> {
                    val acik = call.argument<Boolean>("acik") ?: false
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                        setShowWhenLocked(acik)
                        setTurnScreenOn(acik)
                    }
                    result.success(null)
                }
                "rahatsizEtmeIzni" -> result.success(nm.isNotificationPolicyAccessGranted)
                "rahatsizEtmeIzniIste" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
                    result.success(null)
                }
                "rahatsizEtme" -> {
                    // Yalnızca izin varsa; uygulama yalnızca kendi açtığını kapatır (Dart tarafı izler)
                    if (!nm.isNotificationPolicyAccessGranted) { result.success(false); return@setMethodCallHandler }
                    val acik = call.argument<Boolean>("acik") ?: false
                    nm.setInterruptionFilter(
                        if (acik) NotificationManager.INTERRUPTION_FILTER_PRIORITY
                        else NotificationManager.INTERRUPTION_FILTER_ALL)
                    result.success(true)
                }
                "rahatsizEtmeAcikMi" -> result.success(nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL)
                else -> result.notImplemented()
            }
        }
    }
}
