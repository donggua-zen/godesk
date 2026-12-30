// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package org.godesk.native_plugin

import android.content.Context
import android.net.wifi.WifiManager
import android.os.Build
import android.util.Log

/** One owner per session so ending a viewer cannot release another session's lock. */
internal class SessionWifiLock(context: Context) {
    private val app = context.applicationContext
    private var lock: WifiManager.WifiLock? = null

    @Suppress("DEPRECATION")
    fun setActive(active: Boolean) {
        if (active == (lock != null)) return
        try {
            if (active) {
                val wifi = app.getSystemService(WifiManager::class.java) ?: return
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                lock = wifi.createWifiLock(mode, "GoDesk:session").apply { acquire() }
            } else {
                lock?.release()
                lock = null
            }
        } catch (e: RuntimeException) {
            // A missing or restricted Wi-Fi service must not abort the session.
            Log.w("GoDesk", "Could not change session Wi-Fi lock", e)
        }
    }
}
