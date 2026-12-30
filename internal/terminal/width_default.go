// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

//go:build !darwin || ios || !cgo

package terminal

// ConPTY and older hosts do not provide POSIX wcwidth. Keep xterm's
// Unicode 15 grapheme handling unless the host supplies a scalar table.
func hostWidths() []uint32 { return nil }

func shellWidthOverrides() []uint32 { return nil }
