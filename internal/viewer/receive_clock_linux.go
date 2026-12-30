// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

//go:build linux || android

package viewer

import "golang.org/x/sys/unix"

// Android System.nanoTime uses CLOCK_MONOTONIC, the same local clock.
func localMonotonicNS() int64 {
	var ts unix.Timespec
	if unix.ClockGettime(unix.CLOCK_MONOTONIC, &ts) != nil {
		return 0
	}
	return ts.Sec*1_000_000_000 + ts.Nsec
}
