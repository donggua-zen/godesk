// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package main

/*
#include <stdint.h>
#include <stdlib.h>

typedef void (*godesk_frame_cb)(uintptr_t ctx, uint8_t kind, const uint8_t *data, int32_t length);

static inline void godesk_invoke_frame_cb(godesk_frame_cb cb, uintptr_t ctx, uint8_t kind, const uint8_t *data, int32_t length) {
	if (cb != NULL) {
		cb(ctx, kind, data, length);
	}
}
*/
import "C"

import "unsafe"
import "github.com/dingd/godesk/internal/logging"

//export godesk_log_start
func godesk_log_start(dir *C.char) { logging.Start(C.GoString(dir), "mobile") }

//export godesk_viewer_start
func godesk_viewer_start(origin *C.char, codecs *C.char, cb C.godesk_frame_cb, ctx C.uintptr_t) C.int64_t {
	if origin == nil {
		return 0
	}
	originStr := C.GoString(origin)
	codecsStr := "h264"
	if codecs != nil {
		codecsStr = C.GoString(codecs)
	}
	return C.int64_t(startSession(originStr, codecsStr, func(kind byte, data []byte) {
		if len(data) == 0 {
			C.godesk_invoke_frame_cb(cb, ctx, C.uint8_t(kind), nil, 0)
			return
		}
		ptr := C.CBytes(data)
		defer C.free(ptr)
		C.godesk_invoke_frame_cb(cb, ctx, C.uint8_t(kind), (*C.uint8_t)(ptr), C.int32_t(len(data)))
	}))
}

//export godesk_viewer_send
func godesk_viewer_send(id C.int64_t, data *C.uint8_t, length C.int32_t) C.int32_t {
	if data == nil || length <= 0 {
		return 0
	}
	raw := C.GoBytes(unsafe.Pointer(data), C.int(length))
	if sendSession(int64(id), raw) {
		return 1
	}
	return 0
}

//export godesk_viewer_stop
func godesk_viewer_stop(id C.int64_t) {
	stopSession(int64(id))
}

func main() {}
