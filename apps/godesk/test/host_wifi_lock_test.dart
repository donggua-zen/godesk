// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godesk_app/state.dart';
import 'package:godesk_ui/godesk_ui.dart';

void main() {
  testWidgets(
    'Android host signals only session edges and releases on dispose',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const channel = MethodChannel('godesk_native/remote');
      final messenger = tester.binding.defaultBinaryMessenger;
      final changes = <bool>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'hostSessionActive') {
          changes.add(call.arguments as bool);
        }
        return null;
      });
      final appearance = ORAppearance();
      try {
        final state = AppState(appearance: appearance);
        state.controlled = true;
        state.controlled = true;
        state.controlled = false;
        state.controlled = true;
        state.dispose();
        await tester.pump();
        expect(changes, [true, false, true, false]);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
        appearance.dispose();
      }
    },
  );
}
