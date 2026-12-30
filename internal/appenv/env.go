// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

// Package appenv reads process configuration shared by the GoDesk service and helpers.
package appenv

import "os"

// Get reads the GODESK_ setting for name.
func Get(name string) string {
	return os.Getenv("GODESK_" + name)
}
