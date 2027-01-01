package com.kcvpn.app.kc_vpn

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.net.Uri
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val TAG = "KCVPN"
        private const val CHANNEL = "kcvpn.native/vpn"
        private const val REQ_VPN_PERMISSION = 2401
    }
    private var portSocks = 1082
    private var resultatEnAttente: MethodChannel.Result? = null
    @Volatile private var demarrageEnCours = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "demarrerVpn" -> { portSocks = call.argument<Int>("port") ?: 1082; demanderPermissionVpn(result) }
                    "arreterVpn" -> arreterVpnSafe(result)
            "demanderExemptionBatterie" -> demanderExemptionBatterie(result)
                    "journal" -> safeSuccess(result, listOf("kcvpn.log", "hev.log").map { java.io.File(cacheDir, it) }.filter { it.exists() }.joinToString("\n") { it.readText().takeLast(2000) })
                    "stats" -> safeSuccess(result, TProxyBridge.statsSafe())
                    else -> safeNotImplemented(result)
                }
            } catch (t: Throwable) { Log.e(TAG, "MethodChannel ${call.method} failed", t); safeError(result, "VPN_ERROR", t.message ?: "Erreur native") }
        }
    }
    private fun demanderPermissionVpn(result: MethodChannel.Result) {
        if (demarrageEnCours || resultatEnAttente != null) { safeSuccess(result, false); return }
        val prepareIntent = try { VpnService.prepare(this) } catch (t: Throwable) { Log.e(TAG, "prepare failed", t); safeError(result, "PREPARE_FAILED", t.message ?: "Préparation VPN impossible"); return }
        if (prepareIntent != null) {
            resultatEnAttente = result; demarrageEnCours = true
            try { @Suppress("DEPRECATION") startActivityForResult(prepareIntent, REQ_VPN_PERMISSION) }
            catch (t: Throwable) { Log.e(TAG, "startActivityForResult failed", t); resultatEnAttente = null; demarrageEnCours = false; safeError(result, "PERMISSION_INTENT_FAILED", t.message ?: "Intent VPN impossible") }
        } else { demarrerServiceVpnSafe(result) }
    }
    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION") super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_VPN_PERMISSION) return
        val pending = resultatEnAttente; resultatEnAttente = null; demarrageEnCours = false
        if (pending == null) return
        if (resultCode == Activity.RESULT_OK) demarrerServiceVpnSafe(pending) else safeSuccess(pending, false)
    }
    private fun demarrerServiceVpnSafe(result: MethodChannel.Result) {
        try {
            val intent = Intent(this, KcVpnService::class.java).apply { action = KcVpnService.ACTION_CONNECTER; putExtra("socksPort", portSocks) }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ContextCompat.startForegroundService(this, intent) else startService(intent)
            safeSuccess(result, true)
        } catch (t: Throwable) { Log.e(TAG, "demarrerServiceVpnSafe failed", t); safeError(result, "START_FAILED", t.message ?: "Démarrage service impossible") }
        finally { demarrageEnCours = false }
    }
    private fun arreterVpnSafe(result: MethodChannel.Result) {
        try {
            val intent = Intent(this, KcVpnService::class.java).apply { action = KcVpnService.ACTION_DECONNECTER }
            startService(intent); safeSuccess(result, true)
        } catch (t: Throwable) { Log.e(TAG, "arreterVpnSafe failed", t); safeError(result, "STOP_FAILED", t.message ?: "Arrêt impossible") }
        finally { resultatEnAttente = null; demarrageEnCours = false }
    }
    private fun demanderExemptionBatterie(result: MethodChannel.Result) {
            try {
                val pm = getSystemService(PowerManager::class.java)
                if (pm != null && pm.isIgnoringBatteryOptimizations(packageName)) { safeSuccess(result, true); return }
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply { data = Uri.parse("package:$packageName") }
                try { startActivity(intent); safeSuccess(result, true) } catch (e: Exception) { safeSuccess(result, false) }
            } catch (e: Exception) { safeError(result, "BATTERY_FAILED", e.message ?: "Exemption impossible") }
        }
        private fun safeSuccess(r: MethodChannel.Result, v: Any?) { try { r.success(v) } catch (_: Throwable) {} }
    private fun safeError(r: MethodChannel.Result, c: String, m: String) { try { r.error(c, m, null) } catch (_: Throwable) {} }
    private fun safeNotImplemented(r: MethodChannel.Result) { try { r.notImplemented() } catch (_: Throwable) {} }
}
