package com.kcvpn.app.kc_vpn

/**
 * Déclaration des méthodes natives implémentées dans
 * native/android_vpn/jni/kc_vpn_jni.c, lui-même construit sur
 * hev-socks5-tunnel (tun2socks). Le nom de la bibliothèque doit
 * correspondre à LOCAL_MODULE dans Android.mk.
 */
object TProxyBridge {
    var estChargee = false
        private set
    init {
        try {
            System.loadLibrary("kcvpnjni")
            estChargee = true
        } catch (e: Throwable) {
            android.util.Log.w("TProxyBridge", "lib native absente, mode SOCKS seul: $e")
            estChargee = false
        }
    }

    external fun nativeDemarrer(cheminConfig: String, fd: Int)
    external fun nativeArreter()
    external fun nativeStats(): LongArray // [tx_paquets, tx_octets, rx_paquets, rx_octets]
}
