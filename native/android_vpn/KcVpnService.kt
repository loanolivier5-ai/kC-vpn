package com.kcvpn.app.kc_vpn

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.File

/**
 * VPN système Android : capture TOUT le trafic du téléphone et le relaie
 * vers le proxy SOCKS5 local (127.0.0.1:1080) ouvert par le tunnel SSH
 * côté Dart (dartssh2 / forwardDynamic dans vpn_service.dart).
 *
 * Le vrai travail de "paquet IP -> connexion SOCKS5" est fait par la
 * bibliothèque native hev-socks5-tunnel (tun2socks), appelée ici via JNI.
 * Voir native/android_vpn/README.md pour l'intégration NDK exacte.
 */
class KcVpnService : VpnService() {

    companion object {
        private const val TAG = "KcVpnService"
        const val ACTION_CONNECTER = "com.kcvpn.app.CONNECTER"
        const val ACTION_DECONNECTER = "com.kcvpn.app.DECONNECTER"

    }

    private var tun: ParcelFileDescriptor? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_CONNECTER -> { socksPort = intent?.getIntExtra("socksPort", 1082) ?: 1082; demarrerTunnel() }
            ACTION_DECONNECTER -> arreterTunnel()
        }
        return START_STICKY
    }

    private fun demarrerTunnel() {
        if (tun != null) return // déjà connecté

        val builder = Builder()
            .setSession("KC-vpn")
            .addAddress("10.10.10.2", 32)
            .addDnsServer("1.1.1.1")
            .addRoute("0.0.0.0", 0)
            .setMtu(8500)

        // Évite que le trafic de l'appli elle-même ne reboucle dans son
        // propre tunnel (sinon la connexion SSH se bloque elle-même).
        try {
            builder.addDisallowedApplication(packageName)
        } catch (e: Exception) {
            Log.w(TAG, "addDisallowedApplication a échoué: $e")
        }

        tun = builder.establish()
        if (!TProxyBridge.estChargee) { Log.w(TAG, "TUN sans tun2socks, on ne demarre pas le natif"); return }
        val fd = tun?.fd ?: run {
            Log.e(TAG, "Impossible d'établir l'interface TUN")
            return
        }

        val config = genererConfigYaml()
        val cheminConfig = File(filesDir, "tun2socks.yml")
        cheminConfig.writeText(config)

        Thread {
            try {
                TProxyBridge.nativeDemarrer(cheminConfig.absolutePath, fd)
            } catch (e: Exception) {
                Log.e(TAG, "Erreur tun2socks: $e")
            }
        }.start()
    }

    private fun arreterTunnel() {
        try {
            TProxyBridge.nativeArreter()
        } catch (e: Exception) {
            Log.w(TAG, "nativeArreter a échoué: $e")
        }
        tun?.close()
        tun = null
        stopSelf()
    }

    /**
     * Config minimale pour hev-socks5-tunnel : redirige tout vers le
     * proxy SOCKS5 local ouvert par le tunnel SSH (dartssh2) sur le port
     * 1080. Voir leur documentation pour les options avancées (IPv6,
     * exclusions de route, etc.)
     */
    private var socksPort = 1082
    private fun genererConfigYaml(): String = """
        tunnel:
          name: tun0
          mtu: 8500
          ipv4: 10.10.10.2
        socks5:
          port: $socksPort
          address: 127.0.0.1
          udp: udp
    """.trimIndent()

    override fun onDestroy() {
        arreterTunnel()
        super.onDestroy()
    }
}
