// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'package:material_ui/material_ui.dart';
import 'package:godesk_ui/godesk_ui.dart';

/// Keep the toolbar and scrolling pane on the same lightly tinted canvas.
class DesktopDeviceSurface extends StatelessWidget {
  const DesktopDeviceSurface({super.key, required this.bar, required this.body});

  final ORTopBar bar;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final c = context.or.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(c.accent.withValues(alpha: .055), c.surfaceMuted),
            c.surfaceMuted,
          ],
          stops: const [0, .7],
        ),
      ),
      child: Column(children: [bar, Expanded(child: body)]),
    );
  }
}

BoxDecoration desktopDeviceCard(
  ORColors c, {
  bool active = false,
  bool pressed = false,
}) => BoxDecoration(
  color: pressed ? Color.alphaBlend(c.pressed, c.surfaceRaised) : c.surfaceRaised,
  borderRadius: BorderRadius.circular(ORRadius.lg),
  border: Border.all(color: active ? c.accent : c.border),
  boxShadow: [
    BoxShadow(
      color: c.scrim.withValues(alpha: active ? .09 : .045),
      blurRadius: active ? 14 : 9,
      offset: const Offset(0, 3),
    ),
  ],
);

/// A quiet status line for light surfaces; the dot is always paired with text.
class DesktopDeviceStatus extends StatelessWidget {
  const DesktopDeviceStatus({
    super.key,
    required this.presence,
    required this.label,
  });

  final ORPresence presence;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.or.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: switch (presence) {
              ORPresence.online => c.online,
              ORPresence.busy => c.warning,
              ORPresence.offline => c.offline,
            },
          ),
        ),
        const SizedBox(width: ORSpace.xs + 2),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.or.text.caption.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}
