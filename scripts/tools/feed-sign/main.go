// SPDX-License-Identifier: GPL-3.0-only
// GoDesk original portions. Copyright (c) 2026 pepedd864.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.

// Signs the update feed. The private key stays out of the repository: pass it
// through GODESK_FEED_KEY (base64 Ed25519 seed) or -key-file.
//
//	go run ./scripts/tools/feed-sign -in feed.json -out update-feed.signed.json
package main

import (
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"strings"
)

func main() {
	in := flag.String("in", "update-feed.json", "unsigned feed payload")
	out := flag.String("out", "update-feed.signed.json", "signed envelope")
	keyFile := flag.String("key-file", "", "file holding the base64 private key")
	flag.Parse()

	raw := strings.TrimSpace(os.Getenv("GODESK_FEED_KEY"))
	if raw == "" && *keyFile != "" {
		data, err := os.ReadFile(*keyFile)
		if err != nil {
			fail(err)
		}
		raw = strings.TrimSpace(string(data))
	}
	if raw == "" {
		fail(fmt.Errorf("set GODESK_FEED_KEY or pass -key-file"))
	}
	seed, err := base64.StdEncoding.DecodeString(raw)
	if err != nil || len(seed) != ed25519.SeedSize {
		fail(fmt.Errorf("private key must be a base64 ed25519 seed"))
	}

	payload, err := os.ReadFile(*in)
	if err != nil {
		fail(err)
	}
	var probe map[string]any
	if err := json.Unmarshal(payload, &probe); err != nil {
		fail(fmt.Errorf("payload is not JSON: %w", err))
	}

	key := ed25519.NewKeyFromSeed(seed)
	envelope := map[string]any{
		"payload":   string(payload),
		"signature": base64.StdEncoding.EncodeToString(ed25519.Sign(key, payload)),
	}
	encoded, err := json.MarshalIndent(envelope, "", "  ")
	if err != nil {
		fail(err)
	}
	if err := os.WriteFile(*out, append(encoded, '\n'), 0o644); err != nil {
		fail(err)
	}
	fmt.Printf("signed %s (%d bytes payload) -> %s\n", *in, len(payload), *out)
}

func fail(err error) {
	fmt.Fprintln(os.Stderr, "feed-sign:", err)
	os.Exit(1)
}
