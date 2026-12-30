# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

-keep class org.godesk.native_plugin.GoDeskViewerCore { *; }
-keep interface org.godesk.native_plugin.GoDeskViewerCore$FrameListener { *; }
-keep class * implements org.godesk.native_plugin.GoDeskViewerCore$FrameListener {
    public void onFrame(int, byte[]);
}
