// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

//go:build android

package main

/*
#include <jni.h>
#include <stdint.h>
#include <stdlib.h>

extern JavaVM *g_godesk_vm;

static JNIEnv *godesk_jni_attach(void) {
	if (g_godesk_vm == NULL) return NULL;
	JNIEnv *env = NULL;
	if ((*g_godesk_vm)->GetEnv(g_godesk_vm, (void **)&env, JNI_VERSION_1_6) == JNI_OK) {
		return env;
	}
	if ((*g_godesk_vm)->AttachCurrentThread(g_godesk_vm, &env, NULL) != 0) {
		return NULL;
	}
	return env;
}

static void godesk_jni_detach(void) {
	if (g_godesk_vm != NULL) {
		(*g_godesk_vm)->DetachCurrentThread(g_godesk_vm);
	}
}

static jobject godesk_jni_new_global_ref(JNIEnv *env, jobject obj) {
	return (*env)->NewGlobalRef(env, obj);
}

static void godesk_jni_delete_global_ref(JNIEnv *env, jobject obj) {
	if (env != NULL && obj != NULL) {
		(*env)->DeleteGlobalRef(env, obj);
	}
}

static jmethodID godesk_jni_find_on_frame(JNIEnv *env, jobject listener) {
	jclass cls = (*env)->GetObjectClass(env, listener);
	if (cls == NULL) return NULL;
	jmethodID mid = (*env)->GetMethodID(env, cls, "onFrame", "(I[B)V");
	(*env)->DeleteLocalRef(env, cls);
	return mid;
}

static void godesk_jni_deliver(JNIEnv *env, jobject listener, jmethodID mid, int32_t kind, const uint8_t *data, int32_t length) {
	if (env == NULL || listener == NULL || mid == NULL) return;
	jbyteArray arr = NULL;
	if (data != NULL && length > 0) {
		arr = (*env)->NewByteArray(env, length);
		if (arr != NULL) {
			(*env)->SetByteArrayRegion(env, arr, 0, length, (const jbyte *)data);
		}
	}
	(*env)->CallVoidMethod(env, listener, mid, (jint)kind, arr);
	if ((*env)->ExceptionCheck(env)) {
		(*env)->ExceptionClear(env);
	}
	if (arr != NULL) {
		(*env)->DeleteLocalRef(env, arr);
	}
}

static const char *godesk_jni_get_utf(JNIEnv *env, jstring s) {
	if (s == NULL) return NULL;
	return (*env)->GetStringUTFChars(env, s, NULL);
}

static void godesk_jni_release_utf(JNIEnv *env, jstring s, const char *chars) {
	if (s != NULL && chars != NULL) {
		(*env)->ReleaseStringUTFChars(env, s, chars);
	}
}

static jsize godesk_jni_array_len(JNIEnv *env, jbyteArray arr) {
	if (arr == NULL) return 0;
	return (*env)->GetArrayLength(env, arr);
}

static jbyte *godesk_jni_get_bytes(JNIEnv *env, jbyteArray arr) {
	if (arr == NULL) return NULL;
	return (*env)->GetByteArrayElements(env, arr, NULL);
}

static void godesk_jni_release_bytes(JNIEnv *env, jbyteArray arr, jbyte *elems) {
	if (arr != NULL && elems != NULL) {
		(*env)->ReleaseByteArrayElements(env, arr, elems, JNI_ABORT);
	}
}
*/
import "C"

import (
	"runtime"
	"sync"
	"unsafe"

	"github.com/dingd/godesk/internal/hostio"
	"github.com/dingd/godesk/internal/mobileviewer"
	sigclient "github.com/dingd/godesk/internal/signal/client"
)

type jniFrame struct {
	kind byte
	data []byte
}

//export Java_org_godesk_native_1plugin_GoDeskViewerCore_nativePrepareInitial
func Java_org_godesk_native_1plugin_GoDeskViewerCore_nativePrepareInitial(
	env *C.JNIEnv, cls C.jclass, origin C.jstring, network C.jlong,
) {
	if origin == 0 || network == 0 {
		return
	}
	raw := C.godesk_jni_get_utf(env, origin)
	if raw == nil {
		return
	}
	server := C.GoString(raw)
	C.godesk_jni_release_utf(env, origin, raw)
	sigclient.PrepareInitial(server, uint64(network))
}

//export Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeStart
func Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeStart(
	env *C.JNIEnv, cls C.jclass, origin C.jstring, codecs C.jstring, listener C.jobject,
) C.jlong {
	_ = cls
	if origin == 0 || listener == 0 {
		return 0
	}
	cOrigin := C.godesk_jni_get_utf(env, origin)
	if cOrigin == nil {
		return 0
	}
	originStr := C.GoString(cOrigin)
	C.godesk_jni_release_utf(env, origin, cOrigin)

	codecsStr := "h264"
	if codecs != 0 {
		if cCodecs := C.godesk_jni_get_utf(env, codecs); cCodecs != nil {
			codecsStr = C.GoString(cCodecs)
			C.godesk_jni_release_utf(env, codecs, cCodecs)
		}
	}

	globalListener := C.godesk_jni_new_global_ref(env, listener)
	if globalListener == 0 {
		return 0
	}
	onFrameMID := C.godesk_jni_find_on_frame(env, globalListener)
	if onFrameMID == nil {
		C.godesk_jni_delete_global_ref(env, globalListener)
		return 0
	}

	frames := make(chan jniFrame, 64)
	var framesMu sync.Mutex
	framesClosed := false
	id := startSession(originStr, codecsStr, func(kind byte, data []byte) {
		framesMu.Lock()
		defer framesMu.Unlock()
		if framesClosed {
			return
		}
		if kind == mobileviewer.KindEnded {
			framesClosed = true
			frames <- jniFrame{kind: mobileviewer.KindEnded}
			close(frames)
			return
		}
		frame := jniFrame{kind: kind, data: append([]byte(nil), data...)}
		if kind != hostio.Video && kind != hostio.VideoTimed && kind != hostio.Audio {
			frames <- frame
			return
		}
		select {
		case frames <- frame:
		default:
			// Drop overflow media frames, keeping commands reliable.
		}
	})
	if id == 0 {
		C.godesk_jni_delete_global_ref(env, globalListener)
		return 0
	}
	go func() {
		runtime.LockOSThread()
		defer runtime.UnlockOSThread()
		threadEnv := C.godesk_jni_attach()
		defer func() {
			C.godesk_jni_delete_global_ref(threadEnv, globalListener)
			C.godesk_jni_detach()
		}()
		for f := range frames {
			if len(f.data) == 0 {
				C.godesk_jni_deliver(threadEnv, globalListener, onFrameMID, C.int32_t(f.kind), nil, 0)
			} else {
				ptr := C.CBytes(f.data)
				C.godesk_jni_deliver(threadEnv, globalListener, onFrameMID, C.int32_t(f.kind), (*C.uint8_t)(ptr), C.int32_t(len(f.data)))
				C.free(ptr)
			}
			if f.kind == mobileviewer.KindEnded {
				return
			}
		}
	}()
	return C.jlong(id)
}

//export Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeSend
func Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeSend(
	env *C.JNIEnv, cls C.jclass, handle C.jlong, data C.jbyteArray,
) C.jboolean {
	_ = cls
	length := C.godesk_jni_array_len(env, data)
	if length <= 0 {
		return 0
	}
	elems := C.godesk_jni_get_bytes(env, data)
	if elems == nil {
		return 0
	}
	raw := C.GoBytes(unsafe.Pointer(elems), C.int(length))
	C.godesk_jni_release_bytes(env, data, elems)
	if sendSession(int64(handle), raw) {
		return 1
	}
	return 0
}

//export Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeStop
func Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeStop(
	env *C.JNIEnv, cls C.jclass, handle C.jlong,
) {
	_, _ = env, cls
	stopSession(int64(handle))
}

//export Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeLogStart
func Java_org_godesk_native_1plugin_GoDeskViewerCore_nativeLogStart(env *C.JNIEnv, cls C.jclass, dir C.jstring) {
	raw := C.godesk_jni_get_utf(env, dir)
	if raw != nil {
		godesk_log_start(raw)
		C.godesk_jni_release_utf(env, dir, raw)
	}
}
