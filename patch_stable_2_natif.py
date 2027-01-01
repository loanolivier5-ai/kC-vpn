import pathlib
p = pathlib.Path("native/android_vpn/KcVpnService.kt")
t = p.read_text()
t = t.replace("import android.os.ParcelFileDescriptor", "import android.os.ParcelFileDescriptor\nimport android.os.PowerManager", 1)
t = t.replace("    private var vpnInterface: ParcelFileDescriptor? = null", "    private var vpnInterface: ParcelFileDescriptor? = null\n    private var wakeLock: PowerManager.WakeLock? = null", 1)
# Acquerir au demarrage du tunnel
t = t.replace(
    "                journal(\"establish: OK\")",
    "                journal(\"establish: OK\")\n                try { val pm = getSystemService(PowerManager::class.java); wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, \"KCVPN::Tunnel\"); wakeLock?.acquire(10*60*60*1000L) } catch (_: Throwable) {}",
    1)
# Liberer a l'arret
t = t.replace(
    "    private fun arreterTunnel() {                                running = false",
    "    private fun arreterTunnel() {                                running = false\n                                          try { wakeLock?.let { if (it.isHeld) it.release() } } catch (_: Throwable) {}; wakeLock = null",
    1)
p.write_text(t)
print("natif OK:", "WakeLock" in t and "PARTIAL_WAKE_LOCK" in t)
