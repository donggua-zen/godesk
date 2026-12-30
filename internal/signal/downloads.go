// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package signal

import "net/http"

// Installer platforms the landing page can offer. The URL for each comes from
// the deployment's environment, so a release can move without rebuilding the
// server or editing the page.
var downloadPlatforms = []string{"windows", "android", "macos", "linux"}

// downloadsJSON tells the landing page which installers exist. It never leaks
// a URL the page should not link, and the page hides what is missing.
func (b *broker) downloadsJSON(w http.ResponseWriter, _ *http.Request) {
	published := make(map[string]string, len(b.config.Downloads))
	for _, platform := range downloadPlatforms {
		if url := b.config.Downloads[platform]; url != "" {
			published[platform] = url
		}
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"platforms": published,
		"version":   b.config.Compatibility.ServerVersion,
	})
}

// downloadRedirect sends the visitor to the configured installer. Proxying the
// URL through the deployment keeps the page stable when the hosting provider
// changes, and lets the server decide when a platform is unavailable.
func (b *broker) downloadRedirect(w http.ResponseWriter, r *http.Request) {
	platform := r.PathValue("platform")
	for _, known := range downloadPlatforms {
		if platform != known {
			continue
		}
		if url := b.config.Downloads[platform]; url != "" {
			http.Redirect(w, r, url, http.StatusFound)
			return
		}
		http.Error(w, "该平台安装包尚未发布", http.StatusNotFound)
		return
	}
	http.NotFound(w, r)
}
