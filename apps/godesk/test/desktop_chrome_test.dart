// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:godesk_app/main.dart';
import 'package:godesk_app/pages/all_devices.dart';
import 'package:godesk_app/pages/device_detail.dart';
import 'package:godesk_app/pages/login.dart';
import 'package:godesk_app/state.dart';
import 'package:godesk_ui/godesk_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'text_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTextFonts);

  Future<AppState> boot(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final previous = ORWindowChrome.captionButtons;
    ORWindowChrome.captionButtons = true;
    AppState.demoMode = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 574);
    addTearDown(() {
      tester.view.reset();
      ORWindowChrome.captionButtons = previous;
      debugDefaultTargetPlatformOverride = null;
      AppState.demoMode = false;
    });
    await tester.pumpWidget(const GoDeskApp());
    await tester.pumpAndSettle();
    return AppScope.of(tester.element(find.byType(ORWindowTitleBar)));
  }

  testWidgets('account and settings stay usable when the title bar shrinks', (
    tester,
  ) async {
    await boot(tester);
    final title = find.byType(ORWindowTitleBar);
    expect(
      find.descendant(of: title, matching: find.text('demo')),
      findsOneWidget,
    );
    expect(find.text('demo@example.com'), findsNothing);
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    expect(find.byType(ORDialog), findsOneWidget);
    await tester.tap(find.text('网络'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(640, 480);
    await tester.pumpAndSettle();
    expect(find.text('服务器'), findsOneWidget);
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('完成'));
    await tester.pumpAndSettle();
    expect(find.byType(ORDialog), findsNothing);
    await tester.tap(find.byTooltip('账号'));
    await tester.pumpAndSettle();
    expect(find.text('demo@example.com'), findsOneWidget);
  });

  testWidgets('small desktop login exposes sign up and both login modes', (
    tester,
  ) async {
    final state = await boot(tester);
    tester.view.physicalSize = const Size(640, 480);
    state.loggedIn = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即登录'));
    await tester.pumpAndSettle();
    expect(find.text('注册').hitTestable(), findsOneWidget);
    expect(find.text('忘记密码').hitTestable(), findsOneWidget);
    await tester.tap(find.text('扫码登录'));
    await tester.pumpAndSettle();
    expect(find.byType(ORQrPlaceholder), findsOneWidget);
    await tester.tap(find.text('邮箱密码登录'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
    await tester.tap(find.text('注册'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(4));
    expect(find.text('注册账号').hitTestable(), findsOneWidget);
    expect(find.text('去登录').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginDialog), findsNothing);
  });

  testWidgets('desktop device cards reflow and open the selected computer', (
    tester,
  ) async {
    await boot(tester);
    await tester.tap(find.text('全部设备'));
    await tester.pumpAndSettle();
    final list = find.byType(AllDevicesPage);
    final mac = find.descendant(of: list, matching: find.text('Studio Mac'));
    final pc = find.descendant(of: list, matching: find.text('WIN-OFFICE-PC'));
    expect(tester.getCenter(mac).dx, lessThan(tester.getCenter(pc).dx));
    tester.view.physicalSize = const Size(640, 480);
    await tester.pumpAndSettle();
    expect(tester.getCenter(mac).dy, lessThan(tester.getCenter(pc).dy));
    await tester.ensureVisible(pc);
    await tester.pumpAndSettle();
    await tester.tap(pc);
    await tester.pumpAndSettle();
    expect(find.byType(DeviceDetailPage), findsOneWidget);
    expect(find.text('进入桌面'), findsOneWidget);
    expect(find.byType(ORActionBar), findsOneWidget);
  });
}
