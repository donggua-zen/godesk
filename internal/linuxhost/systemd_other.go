// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

//go:build !linux

package linuxhost

import "errors"

const SystemdUnitName = "godesk-host.service"

func InstallUserService(_, _, _ string, _ bool) (string, error) {
	return "", errors.New("systemd user service installation is only supported on Linux")
}

func UninstallUserService() error {
	return errors.New("systemd user service removal is only supported on Linux")
}
