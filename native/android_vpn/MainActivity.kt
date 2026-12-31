package com.kcvpn.app.kc_vpn

import android.content.Intent
import android.net.VpnService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "kcvpn.native/vpn"
    private var portSocks = 1082
    private var resultatEnAttente: MethodChannel.Result? = null
    private val CODE_VPN = 1001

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
            startActivityForResult(intent, CODE_VPN)
        } else {
            demarrerServiceVpn()
            resultatEnAttente?.success(true)
            resultatEnAttente = null
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == CODE_VPN) {
            if (resultCode == RESULT_OK) {
                demarrerServiceVpn()
                resultatEnAttente?.success(true)
            } else {
                resultatEnAttente?.success(false)
            }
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
