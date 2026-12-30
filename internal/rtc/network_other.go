// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

//go:build (!darwin && !windows) || ios

package rtc

import "context"

// Android delivers default network changes through the viewer command pipe.
func networkChanges(context.Context) <-chan struct{} { return nil }
