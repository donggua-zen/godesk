// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

//go:build !linux

package linuxhost

import sigproto "github.com/dingd/godesk/internal/signal/proto"

func CollectDetails() *sigproto.DeviceDetails {
	return nil
}
