package com.kcvpn.app.kc_vpn

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import java.io.File

class KcVpnService : VpnService() {
    companion object {
        private const val TAG = "KCVPN"
        private const val CHANNEL_ID = "kcvpn_tunnel_channel"
        private const val NOTIF_ID = 1001
        const val ACTION_CONNECTER = "com.kcvpn.app.CONNECTER"
        const val ACTION_DECONNECTER = "com.kcvpn.app.DECONNECTER"
    }
    private var vpnInterface: ParcelFileDescriptor? = null
    private var wakeLock: PowerManager.WakeLock? = null
    @Volatile private var running = false

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return try {
            when (intent?.action) {
                ACTION_DECONNECTER -> { arreterTunnel(); START_NOT_STICKY }
                ACTION_CONNECTER, null -> {
                    File(cacheDir, "kcvpn.log").delete()
                    File(cacheDir, "hev.log").delete()
                    journal("service: demarre, lib=${TProxyBridge.estChargee} ${TProxyBridge.erreur}")
                    promoteForegroundSafe()
                    if (!TProxyBridge.estChargee) { Log.e(TAG, "libkcvpnjni non chargée, arrêt propre"); arreterTunnel(); return START_NOT_STICKY }
                    val socksPort = intent?.getIntExtra("socksPort", 1082) ?: 1082
                    if (!demarrerTunnel(socksPort)) { arreterTunnel(); return START_NOT_STICKY }
                    START_STICKY
                }
                else -> START_NOT_STICKY
            }
        } catch (t: Throwable) { journal("onStartCommand: $t"); arreterTunnel(); START_NOT_STICKY }
    }

    private fun journal(m: String) {
        Log.i(TAG, m)
        try { File(cacheDir, "kcvpn.log").appendText("$m\n") } catch (_: Throwable) {}
    }

    private fun promoteForegroundSafe() {
        try {
            val nm = getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                nm?.createNotificationChannel(NotificationChannel(CHANNEL_ID, "KC-VPN Service", NotificationManager.IMPORTANCE_LOW))
            }
            val notif: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
                .setContentTitle("KC-VPN").setContentText("Tunnel actif")
                .setSmallIcon(android.R.drawable.ic_lock_idle_lock).setOngoing(true).build()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            } else { startForeground(NOTIF_ID, notif) }
        } catch (t: Throwable) { journal("notification: $t") }
    }

    private fun ecrireConfig(socksPort: Int): String {
        val f = File(cacheDir, "hev-socks5-tunnel.yml")
        f.writeText("tunnel:\n  mtu: 1400\nsocks5:\n  address: 127.0.0.1\n  port: $socksPort\n  udp: 'tcp'\nmapdns:\n  address: 198.18.0.2\n  port: 53\n  network: 100.64.0.0\n  netmask: 255.192.0.0\n  cache-size: 10000\nmisc:\n  log-file: '${File(cacheDir, "hev.log").absolutePath}'\n  log-level: warn\n")
        return f.absolutePath
    }

    private fun demarrerTunnel(socksPort: Int): Boolean {
        if (running) return true
        return try {
            val builder = Builder().setSession("KC-VPN").addAddress("10.66.0.2", 32).addRoute("0.0.0.0", 0).setMtu(1400).addDnsServer("198.18.0.2")
            try { builder.addDisallowedApplication(packageName) } catch (t: Throwable) { Log.e(TAG, "addDisallowed skipped", t) }
            val pfd = builder.establish() ?: run { journal("establish: null (permission VPN)"); return false }
            journal("establish: OK")
                try { val pm = getSystemService(PowerManager::class.java); wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "KCVPN::Tunnel"); wakeLock?.acquire(10*60*60*1000L) } catch (_: Throwable) {}
            vpnInterface = pfd
            val ok = TProxyBridge.demarrerSafe(ecrireConfig(socksPort), pfd.fd)
            running = ok; ok
        } catch (t: Throwable) { journal("demarrerTunnel: $t"); false }
    }

    private fun arreterTunnel() {
        running = false
        try { wakeLock?.let { if (it.isHeld) it.release() } } catch (_: Throwable) {}; wakeLock = null
        TProxyBridge.arreterSafe()
        try { vpnInterface?.close() } catch (t: Throwable) { Log.e(TAG, "close failed", t) }
        finally { vpnInterface = null; try { stopForeground(STOP_FOREGROUND_REMOVE) } catch (_: Throwable) {}; stopSelf() }
    }
    override fun onTaskRemoved(rootIntent: Intent?) {
        // Swipe des recents : NE PAS couper le tunnel, relancer en foreground
        journal("onTaskRemoved: maintien tunnel")
        try { promoteForegroundSafe() } catch (_: Throwable) {}
        val i = Intent(this, KcVpnService::class.java).apply { action = ACTION_CONNECTER }
        try { startService(i) } catch (_: Throwable) {}
        super.onTaskRemoved(rootIntent)
    }
    override fun onRevoke() {
        journal("onRevoke: VPN revoque, arret propre")
        arreterTunnel()
        super.onRevoke()
    }
    override fun onDestroy() { arreterTunnel(); super.onDestroy() }
}
