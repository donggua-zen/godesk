// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package org.godesk.native_plugin

import android.os.Handler
import android.os.Looper
import java.io.File
import java.util.concurrent.Executors

internal class RemoteFiles(server: String, workspace: File, terminal: Boolean = false, private val event: (String?) -> Unit) {
    private val queue = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var active = true
    private val handle: Long

    init {
        check(GoDeskViewerCore.loaded) { "helper_missing" }
        check(terminal || workspace.isDirectory || workspace.mkdirs()) { "workspace_missing" }
        handle = GoDeskViewerCore.nativeStart(server, if (terminal) "terminal" else "files:${workspace.canonicalPath}", object : GoDeskViewerCore.FrameListener {
            override fun onFrame(kind: Int, data: ByteArray?) {
                val body = data?.toString(Charsets.UTF_8)
                main.post {
                    if (active) {
                        if (kind == GoDeskViewerCore.KIND_ENDED) {
                            active = false
                            queue.shutdown()
                            event(null)
                        } else if (kind == GoDeskViewerCore.KIND_COMMAND && body != null) event(body)
                    }
                }
            }
        })
        check(handle > 0) { "start_failed" }
    }

    fun send(body: String) {
        if (!active) return
        queue.execute { checkSend(body.toByteArray(Charsets.UTF_8)) }
    }

    private fun checkSend(body: ByteArray) {
        if (GoDeskViewerCore.nativeSend(handle, body)) return
        main.post { if (active) { stop(); event(null) } }
    }

    fun stop() {
        if (!active) return
        active = false
        queue.execute { GoDeskViewerCore.nativeStop(handle) }
        queue.shutdown()
    }
}
