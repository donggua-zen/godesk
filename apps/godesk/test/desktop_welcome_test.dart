// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:godesk_app/lan_directory.dart';
import 'package:godesk_app/main.dart';
import 'package:godesk_app/pages/all_devices.dart';
import 'package:godesk_app/pages/desktop_welcome.dart';
import 'package:godesk_app/pages/login.dart';
import 'package:godesk_app/state.dart';
import 'package:godesk_ui/godesk_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _boot(
  WidgetTester tester, {
  bool captionButtons = true,
  ORAppearance? appearance,
}) async {
  SharedPreferences.setMockInitialValues({});
  final previous = ORWindowChrome.captionButtons;
  ORWindowChrome.captionButtons = captionButtons;
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  tester.view.physicalSize = const Size(844, 574);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.reset();
    debugDefaultTargetPlatformOverride = null;
    ORWindowChrome.captionButtons = previous;
  });
  await tester.pumpWidget(GoDeskApp(initialAppearance: appearance));
  await tester.pumpAndSettle();
  // The mocked native host-name request times out after two seconds.
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  return AppScope.of(tester.element(find.byType(DesktopWelcome)));
}

void main() {
  testWidgets('desktop has one title bar and a full-width sign-in entry', (
    tester,
  ) async {
    await _boot(tester);
    expect(find.byType(ORSidebar), findsNothing);
    expect(find.byType(ORWindowTitleBar), findsOneWidget);
    expect(find.byType(ORTopBar), findsNothing);
    expect(find.byTooltip('账号'), findsOneWidget);
    expect(find.byTooltip('菜单'), findsOneWidget);
    expect(tester.getSize(find.byType(DesktopWelcome)).width, 844);
    expect(find.text('全部设备'), findsNothing);
    expect(find.text('同一网络下配对，无需登录'), findsOneWidget);
    // The hint is part of the button, not just its label.
    await tester.tap(find.text('登录同一账号，跨网络访问'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
  });

  testWidgets('only pairing, not discovery, opens the list', (tester) async {
    final state = await _boot(tester, captionButtons: false);
    expect(find.byType(ORTopBar), findsOneWidget);
    expect(find.byTooltip('菜单'), findsOneWidget);
    final lan = state.lan;
    final pc = LanPeer('b' * 32, 'Office', 'windows', 'd' * 64);
    final phone = LanPeer('c' * 32, 'Phone', 'ios', 'e' * 64);
    lan.origin = 'http://127.0.0.1:54321';
    lan.seen[pc.id] = pc;
    lan.seen[phone.id] = phone;
    lan.changed();
    await tester.pumpAndSettle();
    expect(find.text('附近有 1 台设备，免登录'), findsOneWidget);
    expect(find.byType(ORSidebar), findsNothing);
    Focus.of(tester.element(find.text('局域网配对'))).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('附近的设备'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
    expect(lan.paired, isEmpty);

    lan.paired[pc.id] = pc..trusted = true;
    lan.changed();
    await tester.pumpAndSettle();
    expect(find.byType(ORDialog), findsNothing);
    expect(find.byType(DesktopWelcome), findsNothing);
    expect(find.byType(ORSidebar), findsOneWidget);
    expect(find.byType(AllDevicesPage), findsOneWidget);
    lan.paired.clear();
    lan.changed();
    await tester.pumpAndSettle();
    expect(find.byType(DesktopWelcome), findsOneWidget);
  });

  testWidgets('a collapsed incoming session keeps its sidebar control', (
    tester,
  ) async {
    final state = await _boot(tester);
    state.controlled = true;
    state.controlledExpanded = false;
    await tester.pumpAndSettle();
    expect(find.byType(ORControlledMiniCard), findsOneWidget);
    expect(find.byType(DesktopWelcome), findsNothing);
  });

  testWidgets('dark English layout reflows without losing either action', (
    tester,
  ) async {
    await _boot(
      tester,
      appearance: ORAppearance(
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
      ),
    );
    for (final size in const [
      Size(1080, 720),
      Size(640, 480),
      Size(480, 600),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      final login = find.text('Sign in');
      final lan = find.text('LAN pairing');
      expect(login, findsOneWidget);
      expect(lan, findsOneWidget);
      if (size.width == 480) {
        expect(
          tester.getCenter(lan).dy,
          greaterThan(tester.getCenter(login).dy),
        );
      } else {
        expect(
          tester.getCenter(lan).dx,
          greaterThan(tester.getCenter(login).dx),
        );
      }
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });
}
