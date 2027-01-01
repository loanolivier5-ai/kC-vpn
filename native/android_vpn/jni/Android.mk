LOCAL_PATH := $(call my-dir)

# Hypothèse principale : hev-socks5-tunnel est cloné dans
# native/android_vpn/jni/hev-socks5-tunnel/ et son propre Android.mk peut
# être inclus comme sous-module. Si ce n'est pas le cas (erreur de build
# ndk-build ici), voir le "Plan B" dans native/android_vpn/README.md :
# compiler hev-socks5-tunnel séparément avec `make static` et lier le
# .a obtenu directement, au lieu de ce `include`.
KC_DIR := $(LOCAL_PATH)
include $(KC_DIR)/hev-socks5-tunnel/Android.mk
# hev change LOCAL_PATH : on le restaure
LOCAL_PATH := $(KC_DIR)

include $(CLEAR_VARS)
LOCAL_MODULE := kcvpnjni
LOCAL_SRC_FILES := kc_vpn_jni.c
LOCAL_C_INCLUDES := $(LOCAL_PATH)/hev-socks5-tunnel/src
LOCAL_SHARED_LIBRARIES := hev-socks5-tunnel
LOCAL_LDLIBS := -llog
include $(BUILD_SHARED_LIBRARY)
