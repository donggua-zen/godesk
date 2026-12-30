// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:godesk_ui/godesk_ui.dart';

import '../strings.dart';

/// First connection on a desktop with LAN support. Discovery and pairing
/// remain owned by the directory and its existing dialog.
class DesktopWelcome extends StatelessWidget {
  const DesktopWelcome({
    super.key,
    required this.nearbyCount,
    required this.onLogin,
    required this.onPair,
  });

  final int nearbyCount;
  final VoidCallback onLogin, onPair;

  @override
  Widget build(BuildContext context) {
    final c = context.or.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(c.accent.withValues(alpha: .09), c.surface),
            c.surface,
            c.surfaceMuted,
          ],
          stops: const [0, .65, 1],
        ),
      ),
      child: LayoutBuilder(builder: _layout),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints box) {
    final c = context.or.colors;
    final t = context.or.text;
    final s = S.of(context);
    final compact = box.maxHeight < 480 || box.maxWidth < 680;
    final gap = compact ? ORSpace.lg : ORSpace.xxl;
    // Reserve the image's space before decoding, but let short windows give
    // more room to the actions. Text can wrap and the entire page can scroll.
    final artHeight = math.min(
      box.maxWidth * 240 / 840,
      (box.maxHeight * (compact ? .39 : .43)).clamp(120.0, 286.0).toDouble(),
    );
    final titleSize = (box.maxWidth / 30).clamp(24.0, 32.0).toDouble();
    final stacked =
        box.maxWidth < 570 || MediaQuery.textScalerOf(context).scale(14) > 17;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(ORSpace.lg),
        child: Column(
          children: [
            Image.asset(
              'assets/illustrations/connection.webp',
              width: double.infinity,
              height: artHeight,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
            const SizedBox(height: ORSpace.sm),
            Semantics(
              header: true,
              child: Text(
                s.landingTitle,
                style: t.display.copyWith(fontSize: titleSize),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: ORSpace.sm),
            Text(
              s.landingStart,
              style: t.body.copyWith(color: c.textSecondary),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: gap),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: _actions(s, compact: compact, stacked: stacked),
            ),
            SizedBox(height: gap),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(AppIcons.verifiedUser, size: 16, color: c.textSecondary),
                const SizedBox(width: ORSpace.xs),
                Flexible(
                  child: Text(
                    s.landingSafety,
                    style: t.caption.copyWith(color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(S s, {required bool compact, required bool stacked}) {
    final login = _ConnectionAction(
      primary: true,
      compact: compact,
      icon: AppIcons.language,
      title: s.landingAccount,
      hint: s.landingAccountHint,
      onTap: onLogin,
    );
    final pair = _ConnectionAction(
      compact: compact,
      icon: Icons.lan_outlined,
      title: s.lanPairTitle,
      hint: s.landingPairHint(nearbyCount),
      onTap: onPair,
    );
    if (stacked) {
      return Column(
        children: [
          login,
          const SizedBox(height: ORSpace.md),
          pair,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: login),
          const SizedBox(width: ORSpace.lg),
          Expanded(child: pair),
        ],
      ),
    );
  }
}

class _ConnectionAction extends StatelessWidget {
  const _ConnectionAction({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
    required this.compact,
    this.primary = false,
  });

  final IconData icon;
  final String title, hint;
  final VoidCallback onTap;
  final bool primary, compact;

  @override
  Widget build(BuildContext context) {
    final c = context.or.colors;
    final t = context.or.text;
    final tint = primary ? c.accent : ORAccent.teal.resolve(c.brightness);
    final foreground = primary ? c.onAccent : c.textPrimary;
    final secondary = primary ? c.onAccent : c.textSecondary;
    final tileSize = compact ? 40.0 : 46.0;
    // The lighter accent presets also need contrast against white labels.
    final shade = (tint.computeLuminance() - .11).clamp(.08, .42).toDouble();
    final strong = Color.lerp(tint, Colors.black, shade)!;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : ORMotion.fast;
    final content = Row(
      children: [
        Container(
          width: tileSize,
          height: tileSize,
          decoration: BoxDecoration(
            color: primary
                ? c.onAccent.withValues(alpha: .17)
                : tint.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(ORRadius.lg),
          ),
          child: Icon(icon, color: primary ? foreground : tint, size: 24),
        ),
        const SizedBox(width: ORSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: t.headline.copyWith(color: foreground, fontSize: 17),
              ),
              const SizedBox(height: ORSpace.xs),
              Text(
                hint,
                style: t.label.copyWith(
                  color: secondary,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: ORSpace.sm),
        Icon(AppIcons.forward, color: secondary, size: 20),
      ],
    );
    return ORPressable(
      onTap: onTap,
      builder: (context, state) {
        final active = state.focused || state.hovered;
        final lift = active ? -2.0 : 0.0;
        final border = active ? tint : c.border;
        return AnimatedContainer(
          duration: duration,
          curve: ORMotion.standard,
          transform: Matrix4.translationValues(0, state.pressed ? 1 : lift, 0),
          constraints: BoxConstraints(minHeight: compact ? 84 : 98),
          padding: EdgeInsets.all(compact ? ORSpace.lg : ORSpace.inset),
          decoration: BoxDecoration(
            color: primary ? null : c.surfaceRaised,
            gradient: primary
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [strong, Color.lerp(strong, Colors.black, .14)!],
                  )
                : null,
            borderRadius: BorderRadius.circular(ORRadius.lg),
            border: Border.all(color: primary ? strong : border),
            boxShadow: [
              BoxShadow(
                color: primary
                    ? tint.withValues(alpha: .19)
                    : c.scrim.withValues(alpha: .07),
                blurRadius: active ? 20 : 14,
                offset: const Offset(0, 5),
              ),
              if (state.focused)
                BoxShadow(color: tint.withValues(alpha: .5), spreadRadius: 3),
            ],
          ),
          child: content,
        );
      },
    );
  }
}
