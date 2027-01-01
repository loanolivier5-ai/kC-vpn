/*
 * Pont JNI entre TProxyBridge.kt (côté Kotlin) et hev-socks5-tunnel
 * (tun2socks). Basé sur l'API C publique officielle et documentée :
 *   int  hev_socks5_tunnel_main_from_file (const char *config_path, int tun_fd);
 *   void hev_socks5_tunnel_quit (void);
 *   void hev_socks5_tunnel_stats (size_t *tx_packets, size_t *tx_bytes,
 *                                 size_t *rx_packets, size_t *rx_bytes);
 *
 * Voir native/android_vpn/README.md pour l'intégration NDK exacte
 * (clonage de hev-socks5-tunnel, Android.mk, etc.)
 */

#include <jni.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

#include "hev-main.h"

static pthread_t thread_tunnel;
static pthread_mutex_t mutex = PTHREAD_MUTEX_INITIALIZER;
static int en_cours = 0;

typedef struct {
    char *chemin_config;
    int fd;
} DonneesThread;

/* Empeche Android d'executer le JNI_OnLoad de libhev */
JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM *vm, void *reserved) {
    return JNI_VERSION_1_6;
}

static void *fil_tunnel(void *arg) {
    DonneesThread *d = (DonneesThread *) arg;
    hev_socks5_tunnel_main_from_file(d->chemin_config, d->fd);
    free(d->chemin_config);
    free(d);
    return NULL;
}

JNIEXPORT void JNICALL
Java_com_kcvpn_app_kc_1vpn_TProxyBridge_nativeDemarrer(JNIEnv *env, jobject thiz,
                                                jstring chemin_config, jint fd) {
    pthread_mutex_lock(&mutex);
    if (en_cours) {
        pthread_mutex_unlock(&mutex);
        return;
    }

    const char *chaine = (*env)->GetStringUTFChars(env, chemin_config, NULL);
    DonneesThread *d = malloc(sizeof(DonneesThread));
    d->chemin_config = strdup(chaine);
    d->fd = fd;
    (*env)->ReleaseStringUTFChars(env, chemin_config, chaine);

    en_cours = 1;
    pthread_create(&thread_tunnel, NULL, fil_tunnel, d);
    pthread_mutex_unlock(&mutex);
}

JNIEXPORT void JNICALL
Java_com_kcvpn_app_kc_1vpn_TProxyBridge_nativeArreter(JNIEnv *env, jobject thiz) {
    pthread_mutex_lock(&mutex);
    if (!en_cours) {
        pthread_mutex_unlock(&mutex);
        return;
    }
    hev_socks5_tunnel_quit();
    pthread_join(thread_tunnel, NULL);
    en_cours = 0;
    pthread_mutex_unlock(&mutex);
}

JNIEXPORT jlongArray JNICALL
Java_com_kcvpn_app_kc_1vpn_TProxyBridge_nativeStats(JNIEnv *env, jobject thiz) {
    size_t tx_paquets = 0, tx_octets = 0, rx_paquets = 0, rx_octets = 0;
    hev_socks5_tunnel_stats(&tx_paquets, &tx_octets, &rx_paquets, &rx_octets);

    jlong valeurs[4] = {
        (jlong) tx_paquets, (jlong) tx_octets,
        (jlong) rx_paquets, (jlong) rx_octets,
    };
    jlongArray resultat = (*env)->NewLongArray(env, 4);
    (*env)->SetLongArrayRegion(env, resultat, 0, 4, valeurs);
    return resultat;
}
