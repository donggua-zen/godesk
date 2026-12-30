// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package lan

import (
	"crypto/ed25519"
	"crypto/rand"
	"encoding/hex"
	"os"
	"path/filepath"
)

// Linux has no bundled native vault. Use an owner-only per-installation key.
func linuxSeed(id string) (string, error) {
	dir, err := os.UserConfigDir()
	if err != nil {
		return "", err
	}
	dir = filepath.Join(dir, "GoDesk", "LAN")
	if err := os.MkdirAll(dir, 0700); err != nil {
		return "", err
	}
	path := filepath.Join(dir, id+".key")
	if st, err := os.Lstat(path); err == nil {
		if !st.Mode().IsRegular() || st.Mode().Perm()&0077 != 0 {
			return "", errDenied
		}
		seed, err := os.ReadFile(path)
		return hex.EncodeToString(seed), err
	}
	file, err := os.OpenFile(path, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return "", err
	}
	seed := make([]byte, ed25519.SeedSize)
	rand.Read(seed)
	_, err = file.Write(seed)
	closeErr := file.Close()
	if err != nil {
		return "", err
	}
	return hex.EncodeToString(seed), closeErr
}
