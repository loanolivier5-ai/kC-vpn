# Module VPN natif Android (KC-vpn)

Ce dossier contient tout ce qu'il faut pour que **tout le trafic du
téléphone** (pas juste un proxy local) passe par le tunnel SSH — ce que
`vpn_service.dart` seul ne peut pas faire.

**⚠️ Recommandation : fais cette intégration avec Claude Code (ou
Android Studio), pas en poussant à l'aveugle sur GitHub Actions.** Cette
partie touche à la compilation native (NDK/Gradle), que je ne peux pas
tester ici faute d'outils — contrairement au reste du projet, une erreur
ici ne se corrigera pas en un ou deux essais à distance.

## Architecture

```
App Flutter (Dart)
    │  MethodChannel "kcvpn.native/vpn"
    ▼
MainActivity.kt  →  demande la permission VPN Android
    │
    ▼
KcVpnService.kt  →  ouvre l'interface TUN (VpnService.Builder)
    │  fd du TUN
    ▼
TProxyBridge.kt  →  méthodes natives (JNI)
    │
    ▼
kc_vpn_jni.c  →  appelle hev-socks5-tunnel (tun2socks)
    │
    ▼
hev-socks5-tunnel  →  relaie les paquets IP vers le proxy SOCKS5 local
                       (127.0.0.1:1080), lui-même ouvert par le tunnel
                       SSH réel (dartssh2, dans vpn_service.dart)
```

## Étapes d'intégration

1. **Copier les fichiers Kotlin** dans le projet Flutter généré :
   ```
   native/android_vpn/MainActivity.kt   → android/app/src/main/kotlin/com/kcvpn/app/MainActivity.kt
   native/android_vpn/KcVpnService.kt   → android/app/src/main/kotlin/com/kcvpn/app/KcVpnService.kt
   native/android_vpn/TProxyBridge.kt   → android/app/src/main/kotlin/com/kcvpn/app/TProxyBridge.kt
   ```
   (remplace le `MainActivity.kt` généré par défaut par `flutter create`)

2. **Récupérer hev-socks5-tunnel** :
   ```bash
   cd native/android_vpn/jni
   git clone --recursive https://github.com/heiher/hev-socks5-tunnel
   ```

3. **Compiler le module natif** :
   ```bash
   cd native/android_vpn/jni
   ndk-build
   ```
   Ça doit produire des `.so` (un par architecture) dans
   `native/android_vpn/jni/libs/`.

   **Si `include $(LOCAL_PATH)/hev-socks5-tunnel/Android.mk` échoue**
   (Plan B) : compile hev-socks5-tunnel à part avec leur propre process
   (`make static` dans leur dossier, en croisant pour chaque ABI avec le
   toolchain du NDK), puis adapte `Android.mk` ici pour faire un simple
   `LOCAL_STATIC_LIBRARIES` pointant vers le `.a` déjà compilé, avec
   `LOCAL_C_INCLUDES` vers leur dossier `include/`. Leur README
   (https://github.com/heiher/hev-socks5-tunnel) documente les deux
   approches.

4. **Copier les `.so` compilés** dans
   `android/app/src/main/jniLibs/<abi>/libkcvpnjni.so` (un dossier par
   ABI : `arm64-v8a`, `armeabi-v7a`, `x86_64`).

5. **Déclarer le service dans `android/app/src/main/AndroidManifest.xml`**,
   à l'intérieur de `<application>` :
   ```xml
   <service android:name=".KcVpnService"
            android:permission="android.permission.BIND_VPN_SERVICE"
            android:exported="false">
       <intent-filter>
           <action android:name="android.net.VpnService" />
       </intent-filter>
   </service>
   ```
   Et juste avant `<application>` :
   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   ```

6. **Appeler depuis Flutter** (déjà fait dans
   `lib/services/vpn_native_bridge.dart`) :
   ```dart
   final bridge = VpnNativeBridge();
   final ok = await bridge.demarrer(); // déclenche la popup de permission
   ```
   Idéalement : appelle `bridge.demarrer()` juste après que
   `VpnService.connecter()` (le tunnel SSH / proxy SOCKS5) soit
   effectivement `connecte`, pour que le VPN système s'appuie sur un
   tunnel déjà actif.

7. **Workflow GitHub Actions** : si tu veux que la compilation NDK se
   fasse sur GitHub Actions plutôt qu'en local, il faudra ajouter un step
   d'installation du NDK (`nttld/setup-ndk@v1` ou
   `sdkmanager "ndk;26.1.10909125"`) et lancer `ndk-build` avant
   `flutter build apk`. Je recommande de valider d'abord que ça compile
   en local (Claude Code/Android Studio) avant de l'automatiser, pour ne
   pas multiplier les allers-retours à l'aveugle sur les logs CI.
