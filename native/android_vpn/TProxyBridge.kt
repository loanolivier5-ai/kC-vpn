package com.kcvpn.app.kc_vpn

import android.util.Log

object TProxyBridge {
    private const val TAG = "KCVPN"
    var estChargee = false
        private set
    var erreur = ""
        private set
    init {
        try {
            System.loadLibrary("kcvpnjni")
            estChargee = true
        } catch (t: Throwable) {
            Log.w(TAG, "lib native absente, mode SOCKS seul: $t")
            estChargee = false
            erreur = t.toString()
        }
    }
    fun statsSafe(): List<Long> {
        if (!estChargee) return emptyList()
        return try { nativeStats().toList() } catch (t: Throwable) { Log.e(TAG, "nativeStats failed", t); emptyList() }
    }
    fun demarrerSafe(cheminConfig: String, fd: Int): Boolean {
        if (!estChargee) return false
        return try { nativeDemarrer(cheminConfig, fd); true } catch (t: Throwable) { Log.e(TAG, "nativeDemarrer failed", t); false }
    }
    fun arreterSafe() {
        if (!estChargee) return
        try { nativeArreter() } catch (t: Throwable) { Log.e(TAG, "nativeArreter failed", t) }
    }
    external fun nativeDemarrer(cheminConfig: String, fd: Int)
    external fun nativeArreter()
    external fun nativeStats(): LongArray
}
