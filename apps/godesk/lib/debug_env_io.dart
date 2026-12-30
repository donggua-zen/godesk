// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'dart:io';

bool debugEvents() =>
    const bool.fromEnvironment('GODESK_DEBUG_EVENTS') || Platform.environment.containsKey('GODESK_DEBUG_EVENTS');

void appendLog(String line) {
  try {
    File('${Directory.systemTemp.path}/godesk_events.log')
        .writeAsStringSync('${DateTime.now().toIso8601String()} $line\n', mode: FileMode.append);
  } catch (_) {}
}

bool skipNative() => Platform.environment.containsKey('GODESK_NO_NATIVE');

/// Debug builds: raw TCP connects, to tell a blocked LAN address from a
/// server problem (loopback is never subject to macOS Local Network rules).
Future<void> probe(List<(String, int)> targets) async {
  for (final (host, port) in targets) {
    final watch = Stopwatch()..start();
    try {
      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 4));
      socket.destroy();
      appendLog('probe $host:$port ok ${watch.elapsedMilliseconds}ms');
    } catch (e) {
      appendLog('probe $host:$port failed ${watch.elapsedMilliseconds}ms $e');
    }
  }
}
