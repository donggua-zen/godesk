// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'package:godesk_client/godesk_client.dart';

typedef DeviceToolHelper = ({String path, Map<String, String> environment});
typedef DeviceToolRunner = Future<String> Function(
  DeviceToolHelper,
  Map<String, Object>,
);

class DeviceToolsRuntime {
  DeviceToolsRuntime(
    GoDeskClient client,
    Future<bool> Function(IncomingDeviceTool) approve,
    void Function(String) error, [
    DeviceToolRunner? run,
  ]);

  Future<List<Map<String, Object>>?> prepare() async => null;
  Future<void> handle(IncomingDeviceTool request) async {}
  Future<void> localPower(String op, bool Function() current) async =>
      throw UnsupportedError(op);
  void stop() {}

  Future<DevicePortMapping> openMapping(
    String device,
    int local,
    int remote,
  ) async => throw UnsupportedError('Port mapping requires the desktop app');
}

abstract class DevicePortMapping {
  int get localPort;
  Future<void> get done;
  Future<void> close();
}
