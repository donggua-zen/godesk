// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'package:material_ui/material_ui.dart';
import 'package:godesk_ui/godesk_ui.dart';

import '../chrome.dart';
import '../dialogs.dart';
import '../mock.dart';
import '../state.dart';
import '../strings.dart';
import 'desktop_device_surface.dart';
import 'device_info.dart';
import 'device_list.dart' show DeviceSyncNotice;

/// "全部设备": grouped rows with an info button and the add banner.
class AllDevicesPage extends StatelessWidget {
  const AllDevicesPage({super.key, required this.onOpen, this.onBack});
  final ValueChanged<MockDevice> onOpen;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final m = context.or.metrics;
    final c = context.or.colors;
    final t = context.or.text;
    final g = AppScope.of(context);
    final devices = g.devices;
    String? tag(MockDevice d) => d.isThis ? s.thisDevice : g.lanMark(s, d.id);
    Widget infoButton(MockDevice d) => Builder(
      builder: (context) => ORIconButton(
        icon: ORIcons.info,
        iconSize: 18,
        tooltip: s.deviceInfo,
        onPressed: () {
          if (!m.isMobileLayout) {
            showDeviceInfoDialog(context, d);
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (infoContext) => DeviceInfoPage(
                device: d,
                onOpenHome: d.supportsRemoteControl
                    ? () {
                        Navigator.of(infoContext).pop();
                        onOpen(d);
                      }
                    : null,
              ),
            ),
          );
        },
      ),
    );
    Widget row(MockDevice d) => ORDeviceRow(
      name: d.name,
      platform: d.platform,
      presence: d.presence,
      tag: tag(d),
      onTap: d.controllable ? () => onOpen(d) : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          infoButton(d),
          SizedBox(
            width: 28,
            child: d.controllable
                ? Icon(ORIcons.chevronRight, size: 14, color: c.textTertiary)
                : null,
          ),
        ],
      ),
    );
    Widget group(String title, List<MockDevice> list) {
      if (list.isEmpty && g.supportsLan) return const SizedBox.shrink();
      return ORCollapsibleGroup(
        title: title,
        count: list.length,
        trailingChevron: m.isMobileLayout,
        child: m.isMobileLayout
            ? ORListGroup(
                dividerIndent: 53,
                children: [for (final d in list) row(d)],
              )
            : LayoutBuilder(
                builder: (context, box) {
                  // Size to the pane, not the window (which includes a sidebar).
                  final minWidth = 136 + MediaQuery.textScalerOf(context).scale(14) * 10;
                  const gap = ORSpace.md;
                  final columns = ((box.maxWidth + gap) ~/ (minWidth + gap)).clamp(1, 3);
                  final width = (box.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final d in list)
                        SizedBox(
                          key: ValueKey(d.id),
                          width: width,
                          child: _DesktopDeviceTile(
                            device: d,
                            tag: tag(d),
                            info: infoButton(d),
                            onOpen: d.controllable ? () => onOpen(d) : null,
                          ),
                        ),
                    ],
                  );
                },
              ),
      );
    }

    final bar = ORTopBar(
      onBack: onBack,
      backTooltip: s.back,
      title: Text(s.allDevices, style: m.isMobileLayout ? null : t.title),
      actions: m.isMobileLayout ? const [] : const [ToolbarActions()],
    );
    final inset = m.isTablet && !m.isMobileLayout ? ORSpace.lg : m.pagePadding;
    final list = ListView(
      padding: EdgeInsets.fromLTRB(
        inset,
        m.isMobileLayout ? 0 : inset,
        inset,
        ORSpace.xl,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: m.isMobileLayout ? 860 : 980),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (g.deviceSyncFailure case final failure?) ...[
                  DeviceSyncNotice(failure: failure),
                  const SizedBox(height: ORSpace.md),
                ],
                if (g.refreshingDirectory)
                  ORLoadingState(
                    padding: const EdgeInsets.symmetric(vertical: ORSpace.lg),
                    message: s.loadingDevices,
                  ),
                if (g.loggedIn &&
                    !g.refreshingDirectory &&
                    g.showAddBanner &&
                    g.deviceSyncFailure == null) ...[
                  ORInfoBanner(
                    title: s.addOtherDevices,
                    message: s.addOtherHint,
                    icon: AppIcons.addToQueue,
                    onClose: g.dismissAddBanner,
                  ),
                  SizedBox(height: m.isMobileLayout ? ORSpace.xl : ORSpace.sm),
                ],
                group(
                  s.computers,
                  devices.where((d) => !d.platform.isMobile).toList(),
                ),
                if (devices.isNotEmpty)
                  SizedBox(height: m.isMobileLayout ? ORSpace.inset : ORSpace.sm),
                group(
                  s.phones,
                  devices.where((d) => d.platform.isMobile).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (m.isMobileLayout) {
      return Scaffold(
        backgroundColor: c.background,
        appBar: bar,
        body: SafeArea(top: false, child: list),
      );
    }

    return DesktopDeviceSurface(bar: bar, body: list);
  }
}

class _DesktopDeviceTile extends StatelessWidget {
  const _DesktopDeviceTile({
    required this.device,
    required this.tag,
    required this.info,
    required this.onOpen,
  });

  final MockDevice device;
  final String? tag;
  final Widget info;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.or.colors;
    final t = context.or.text;
    final offline = device.presence == ORPresence.offline;
    final status = switch (device.presence) {
      ORPresence.online => s.online,
      ORPresence.busy => s.busy,
      ORPresence.offline => s.offline,
    };
    final content = Row(
      children: [
        ORPlatformIcon(platform: device.platform, size: 40, muted: offline),
        const SizedBox(width: ORSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ORTooltip(
                message: device.name,
                child: Text(
                  device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.headline.copyWith(
                    fontSize: 15,
                    color: offline ? c.textSecondary : c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: ORSpace.xs),
              Row(
                children: [
                  Flexible(
                    child: DesktopDeviceStatus(
                      presence: device.presence,
                      label: tag == null ? '$status  ·  ${device.os}' : status,
                    ),
                  ),
                  if (tag != null) ...[
                    const SizedBox(width: ORSpace.sm),
                    ORTag(label: tag!, accent: true),
                  ],
                ],
              ),
            ],
          ),
        ),
        info,
        if (onOpen != null)
          Icon(AppIcons.forward, size: 18, color: c.accent),
      ],
    );
    return ORPressable(
      onTap: onOpen,
      semanticLabel: device.name,
      builder: (context, state) => AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : ORMotion.fast,
        curve: ORMotion.standard,
        decoration: desktopDeviceCard(
          c,
          active: state.hovered || state.focused,
          pressed: state.pressed,
        ),
        padding: const EdgeInsets.fromLTRB(
          ORSpace.lg,
          ORSpace.lg,
          ORSpace.md,
          ORSpace.lg,
        ),
        child: content,
      ),
    );
  }
}
