package com.kcvpn.app

import android.content.Intent
import android.net.VpnService
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Pont entre Flutter et le VPN système Android (KcVpnService).
 * Remplace le MainActivity.kt par défaut généré par `flutter create`.
 */
class MainActivity : FlutterActivity() {
    private val CHANNEL = "kcvpn.native/vpn"
    private var portSocks = 1082
    private var resultatEnAttente: MethodChannel.Result? = null

    private val lanceurPermissionVpn =
        registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { resultat ->
            if (resultat.resultCode == RESULT_OK) {
                demarrerServiceVpn()
                resultatEnAttente?.success(true)
            } else {
                resultatEnAttente?.success(false)
            }
            resultatEnAttente = null
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "demarrerVpn" -> {
                                           portSocks = call.argument<Int>("port") ?: 1082
                    resultatEnAttente = result
                    demanderPermissionVpn()
                }
                "arreterVpn" -> {
                    val intent = Intent(this, KcVpnService::class.java).apply {
                        action = KcVpnService.ACTION_DECONNECTER
                    }
                    startService(intent)
                    result.success(true)
                }
                "stats" -> {
                    result.success(TProxyBridge.nativeStats().toList())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun demanderPermissionVpn() {
        val intent = VpnService.prepare(this)
        if (intent != null) {
            lanceurPermissionVpn.launch(intent)
        } else {
            demarrerServiceVpn()
            resultatEnAttente?.success(true)
            resultatEnAttente = null
        }
    }

    private fun demarrerServiceVpn() {
        val intent = Intent(this, KcVpnService::class.java).apply {
            action = KcVpnService.ACTION_CONNECTER
            putExtra("socksPort", portSocks)
        }
        startService(intent)
    }
}
