// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:godesk_client/godesk_client.dart';
import 'package:godesk_native/godesk_native.dart';
import 'package:godesk_ui/godesk_ui.dart';

import '../logging/export_tile.dart';
import '../assist_dialogs.dart';
import '../ctl/cli_installer.dart';
import '../file_transfer/transfer_locations.dart';
import '../lan_ui.dart' show LanPublicRow;
import '../macos_app.dart';
import '../pages/keyboard_settings.dart';
import '../pages/login.dart';
import '../pages/macos_general_settings.dart';
import '../pages/settings.dart';
import '../pages/video_settings.dart';
import '../pages/windows_general_settings.dart';
import '../permissions.dart';
import '../state.dart';
import '../strings.dart';

Route<Object?>? _settingsRoute;

/// Opens the inline "设置" dialog inside the main window.
Future<void> showSettingsDialog(BuildContext context) async {
  if (_settingsRoute?.isActive == true) return;
  try {
    await showOUDialog<void>(
      context,
      maxHeight: 600,
      builder: (ctx) {
        _settingsRoute = ModalRoute.of(ctx);
        return const _SettingsDialog();
      },
    );
  } finally {
    if (_settingsRoute?.isActive != true) _settingsRoute = null;
  }
}

class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog();

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.or.colors;
    final g = AppScope.of(context);
    return ORDialog(
      width: 760,
      scrollBody: false,
      closeTooltip: s.done,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ORRadius.xl),
        child: ColoredBox(
          color: c.surfaceRaised,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Keep the title clear of ORDialog's built-in close button.
              Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.fromLTRB(ORSpace.inset, 0, 56, 0),
                child: Row(
                  children: [
                    Icon(AppIcons.settings, size: 22, color: c.accent),
                    const SizedBox(width: ORSpace.cardGap),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(s.settings, style: context.or.text.title),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Use the actual dialog width, not the monitor's size.
                    final compact = box.maxWidth < 680;
                    return Flex(
                      direction: compact ? Axis.vertical : Axis.horizontal,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SettingsNavigation(
                          compact: compact,
                          tab: _tab,
                          onChanged: (i) => setState(() => _tab = i),
                        ),
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.alphaBlend(
                                    c.accent.withValues(alpha: .045),
                                    c.surfaceMuted,
                                  ),
                                  c.surfaceMuted,
                                ],
                              ),
                              border: Border(
                                top: BorderSide(color: c.border),
                                left: compact
                                    ? BorderSide.none
                                    : BorderSide(color: c.border),
                              ),
                            ),
                            child: _SettingsTabContent(
                              tab: _tab,
                              state: g,
                              inset: compact ? ORSpace.md : ORSpace.inset,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsNavigation extends StatelessWidget {
  const _SettingsNavigation({
    required this.compact,
    required this.tab,
    required this.onChanged,
  });

  final bool compact;
  final int tab;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.or.colors;
    final tabs = [
      ORIconTab(icon: Icons.tune_rounded, label: s.general),
      ORIconTab(icon: Icons.shield_outlined, label: s.security2),
      ORIconTab(icon: Icons.keyboard_outlined, label: s.keyboardTab),
      ORIconTab(icon: Icons.language_rounded, label: s.network),
      ORIconTab(icon: Icons.palette_outlined, label: s.appearance),
    ];
    final items = [
      for (var i = 0; i < tabs.length; i++) _item(context, tabs[i], i),
    ];
    if (compact) {
      return LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          primary: false,
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: box.maxWidth),
            child: Padding(
              padding: const EdgeInsets.only(bottom: ORSpace.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: items,
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      width: 172,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.symmetric(
          horizontal: ORSpace.md,
          vertical: ORSpace.lg,
        ),
        child: Column(spacing: ORSpace.xs, children: items),
      ),
    );
  }

  Widget _item(BuildContext context, ORIconTab item, int index) {
    final c = context.or.colors;
    final t = context.or.text;
    final selected = index == tab;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : ORMotion.fast;
    final label = Text(
      item.label,
      style: (compact ? t.label : t.body).copyWith(
        color: selected ? c.textPrimary : c.textSecondary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
    return ORPressable(
      selected: selected,
      onTap: () => onChanged(index),
      builder: (context, state) => AnimatedContainer(
        duration: duration,
        curve: ORMotion.standard,
        constraints: BoxConstraints(minHeight: compact ? 34 : 40),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? ORSpace.sm : ORSpace.md,
          vertical: ORSpace.xs,
        ),
        decoration: BoxDecoration(
          color: state.pressed
              ? c.pressed
              : selected
              ? c.accentSoft
              : state.hovered
              ? c.hover
              : Colors.transparent,
          borderRadius: BorderRadius.circular(ORRadius.md),
          border: Border.all(color: state.focused ? c.accent : Colors.transparent),
        ),
        child: Row(
          mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Icon(
              item.icon,
              size: compact ? 17 : 20,
              color: selected || state.hovered ? c.accent : c.textSecondary,
            ),
            SizedBox(width: compact ? ORSpace.xs : ORSpace.cardGap),
            if (compact) label else Flexible(child: label),
          ],
        ),
      ),
    );
  }
}

class _SettingsTabContent extends StatelessWidget {
  const _SettingsTabContent({
    required this.tab,
    required this.state,
    required this.inset,
  });

  final int tab;
  final AppState state;
  final double inset;

  String _serverLabel(S s, AppState g) {
    final raw = g.server;
    if (raw.isEmpty) return s.serverUnset;
    final uri = Uri.tryParse(raw);
    return uri != null && uri.host.isNotEmpty
        ? uri.host + (uri.hasPort ? ':${uri.port}' : '')
        : raw;
  }

  String _proxyLabel(S s, AppState g) => switch (g.proxyMode) {
    'system' => s.systemProxy,
    'custom' when g.proxyUrl.isNotEmpty => g.proxyUrl,
    _ => s.noProxy,
  };

  Future<void> _editProxy(BuildContext context, AppState g) async {
    final s = S.of(context);
    var mode = g.proxyMode;
    final textController = TextEditingController(text: g.proxyUrl);
    String? error;
    await showOUDialog<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          void save() {
            if (mode == 'custom') {
              final normalized = GoDeskClient.normalizeProxyAddress(
                textController.text,
              );
              if (normalized == null) {
                setModal(() => error = s.proxyInvalid);
                return;
              }
              g.setProxy('custom', normalized);
            } else {
              g.setProxy(mode);
            }
            Navigator.pop(ctx);
          }

          return ORDialog(
            width: 420,
            title: s.proxy,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ORListGroup(
                  children: [
                    ORListRow(
                      title: s.noProxy,
                      trailing: mode == 'none'
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: ctx.or.colors.accent,
                            )
                          : null,
                      onTap: () => setModal(() {
                        mode = 'none';
                        error = null;
                      }),
                    ),
                    ORListRow(
                      title: s.systemProxy,
                      trailing: mode == 'system'
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: ctx.or.colors.accent,
                            )
                          : null,
                      onTap: () => setModal(() {
                        mode = 'system';
                        error = null;
                      }),
                    ),
                    ORListRow(
                      title: s.customProxy,
                      trailing: mode == 'custom'
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: ctx.or.colors.accent,
                            )
                          : null,
                      onTap: () => setModal(() {
                        mode = 'custom';
                        error = null;
                      }),
                    ),
                  ],
                ),
                if (mode == 'custom') ...[
                  const SizedBox(height: ORSpace.md),
                  TextField(
                    controller: textController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: s.proxyAddress,
                      hintText: s.proxyAddressHint,
                      errorText: error,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => save(),
                  ),
                ],
                const SizedBox(height: ORSpace.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ORButton(
                      label: s.cancel,
                      variant: ORButtonVariant.secondary,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    const SizedBox(width: ORSpace.sm),
                    ORButton(label: s.done, onPressed: save),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    textController.dispose();
  }

  Widget _general(S s) {
    const files = [ReceiveFolderRow()];
    final tools = [
      if (!kIsWeb) const ExportTile(),
      if (CliInstaller.supported) const CliToolRow(),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (MacApp.supported)
          MacGeneralSettings(header: s.system, extraRows: files)
        else if (CloseToTray.supported)
          DesktopGeneralSettings(header: s.system, extraRows: files)
        else
          const ORListGroup(children: files),
        if (tools.isNotEmpty) ...[
          const SizedBox(height: ORSpace.lg),
          ORListGroup(header: s.tools, children: tools),
        ],
        const VideoSettings(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final g = state;
    final assist = g.assistSettings;
    final hasFixed = assist?.hasFixedPassword ?? false;
    final body = switch (tab) {
      0 => _general(s),
      1 => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (g.supportsLan && g.lan.port > 0) ...[
            ORListGroup(
              header: s.lanPairTitle,
              children: [
                ORListRow(
                  title: s.lanVisible,
                  subtitle: s.lanVisibleHint,
                  trailing: ORSwitch(
                    value: g.lan.visible,
                    onChanged: g.lan.setVisible,
                  ),
                ),
                LanPublicRow(g.lan),
              ],
            ),
            const SizedBox(height: ORSpace.lg),
          ],
          ORListGroup(
            header: s.session,
            children: [
              if (ORRemote.supported) ...[
                ORListRow(
                  title: s.requireApproval,
                  subtitle: s.approvalScope,
                  trailing: ORSwitch(
                    value: g.requireApproval,
                    onChanged: g.savingApproval ? null : g.setRequireApproval,
                  ),
                ),
                if (g.failedApprovalValue case final bool value)
                  ORListRow(
                    title: s.saveFailed,
                    subtitle: value ? s.approvalNotSaved : s.approvalStillRequired,
                    trailing: ORButton(
                      label: s.retry,
                      variant: ORButtonVariant.secondary,
                      onPressed: () => g.setRequireApproval(value),
                    ),
                  ),
              ],
              if (g.loggedIn || !g.supportsLan) ORListRow(
                title: s.accessPassword,
                subtitle: assist == null
                    ? null
                    : (hasFixed ? s.fixedPasswordSet : s.fixedPasswordUnset),
                onTap: assist == null
                    ? null
                    : () => showFixedPasswordDialog(context, g),
                trailing: ORSwitch(
                  value: hasFixed,
                  onChanged: assist == null
                      ? null
                      : (v) {
                          if (v) {
                            unawaited(showFixedPasswordDialog(context, g));
                          } else {
                            final nextMode =
                                assist.verifyMode ==
                                    AssistSettings.verifyTempAndFixed
                                ? AssistSettings.verifyTempOnly
                                : null;
                            unawaited(
                              g.updateAssistSettings(
                                verifyMode: nextMode,
                                fixedPassword: '',
                              ),
                            );
                          }
                        },
                ),
              ),
              ORListRow(
                title: s.privacyScreen,
                trailing: ORSwitch(
                  value: g.hostPrivacy,
                  onChanged: (v) => g.hostPrivacy = v,
                ),
              ),
              ORListRow(
                title: s.lockOnEnd,
                trailing: ORSwitch(
                  value: g.hostLockOnEnd,
                  onChanged: (v) => g.hostLockOnEnd = v,
                ),
              ),
            ],
          ),
          const HostPermissionRows(),
        ],
      ),
      2 => const KeyboardSection(),
      3 => LayoutBuilder(
        builder: (context, box) {
          // Keep long host names and proxy URLs inside the value column.
          final fieldWidth = box.maxWidth * .55;
          return ORListGroup(
            children: [
              ORListRow(
                title: s.serverAddr,
                icon: Icons.dns_outlined,
                trailing: ORSelectField(
                  width: fieldWidth,
                  value: _serverLabel(s, g),
                  onTap: g.serverLocked
                      ? null
                      : () => showServerAddressPrompt(
                          context,
                          initialServer: g.server,
                          loggedIn: g.loggedIn,
                          onCheck: g.client.checkServer,
                          onSave: g.setServer,
                        ),
                ),
              ),
              ORListRow(
                title: s.proxy,
                icon: Icons.route_outlined,
                trailing: ORSelectField(
                  width: fieldWidth,
                  value: _proxyLabel(s, g),
                  onTap: () => _editProxy(context, g),
                ),
              ),
              if (g.loggedIn || !g.supportsLan)
                ORListRow(
                  title: s.preferRelay,
                  icon: Icons.swap_horiz_rounded,
                  trailing: ORSwitch(
                    value: g.preferRelay,
                    onChanged: (v) => g.preferRelay = v,
                  ),
                ),
            ],
          );
        },
      ),
      _ => AppearanceSection(appearance: g.appearance, framed: false),
    };
    // Give each category its own offset, without keeping inactive permission
    // observers or shortcut recorders mounted after the transition.
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : ORMotion.normal,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, ?current],
      ),
      child: SingleChildScrollView(
        key: PageStorageKey<int>(tab),
        primary: false,
        padding: EdgeInsets.all(inset),
        child: body,
      ),
    );
  }
}

/// "文件接收位置": shows the folder and lets the user pick another one.
class ReceiveFolderRow extends StatefulWidget {
  const ReceiveFolderRow({super.key});

  @override
  State<ReceiveFolderRow> createState() => _ReceiveFolderRowState();
}

class _ReceiveFolderRowState extends State<ReceiveFolderRow> {
  String? _folder;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final folder = await TransferLocations.receiveFolder();
    if (mounted) setState(() => _folder = folder);
  }

  Future<void> _change() async {
    final s = S.of(context);
    final picked = await GoDeskNative.pickDirectory(
      title: s.savePathPick,
      initial: _folder,
    );
    if (picked == null || picked.isEmpty) return;
    await TransferLocations.setReceiveFolder(picked);
    if (mounted) setState(() => _folder = picked);
  }

  Future<void> _reveal() async {
    final folder = await TransferLocations.ensureReceiveFolder();
    if (folder != null) await GoDeskNative.revealInFileManager(folder);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final folder = _folder;
    return ORListRow(
      title: s.savePath,
      subtitle: folder == null ? null : TransferLocations.display(folder),
      onTap: folder == null ? null : () => unawaited(_reveal()),
      trailing: ORButton(
        label: s.change,
        variant: ORButtonVariant.secondary,
        size: ORButtonSize.small,
        onPressed: _change,
      ),
    );
  }
}

class CliToolRow extends StatefulWidget {
  const CliToolRow({super.key});

  @override
  State<CliToolRow> createState() => _CliToolRowState();
}

class _CliToolRowState extends State<CliToolRow> {
  CliStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final status = await CliInstaller.status();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _run(
    Future<CliInstallResult> Function() action,
    String okMessage,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await action();
      final status = await CliInstaller.status();
      if (!mounted) return;
      setState(() => _status = status);
      if (result.ok) {
        showOUToast(context, okMessage);
      } else if (!result.cancelled) {
        showOUToast(context, S.of(context).cliFailedToast);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
    if (mounted) showOUToast(context, S.of(context).cliPathCopied);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final status = _status;
    final state = status?.state ?? CliInstallState.notInstalled;
    final binPath = status?.binPath;
    final target = status?.targetPath ?? '/usr/local/bin/godesk';
    final isWindows = defaultTargetPlatform == TargetPlatform.windows;

    final subtitle = switch (state) {
      CliInstallState.installed => isWindows
          ? s.cliInstalledWindowsSubtitle
          : s.cliInstalledSubtitle(target),
      CliInstallState.outdated => s.cliOutdatedSubtitle,
      CliInstallState.conflict => s.cliConflictSubtitle(target),
      CliInstallState.unavailable => s.cliUnavailableSubtitle,
      CliInstallState.notInstalled => s.cliNotInstalledSubtitle,
    };

    Widget? actionButton;
    switch (state) {
      case CliInstallState.notInstalled:
        actionButton = ORButton(
          label: s.cliInstall,
          variant: ORButtonVariant.secondary,
          size: ORButtonSize.small,
          onPressed: _busy || status == null
              ? null
              : () => unawaited(_run(CliInstaller.install, s.cliInstalledToast)),
        );
      case CliInstallState.outdated:
        actionButton = ORButton(
          label: s.cliUpdatePath,
          variant: ORButtonVariant.primary,
          size: ORButtonSize.small,
          onPressed: _busy
              ? null
              : () => unawaited(_run(CliInstaller.install, s.cliInstalledToast)),
        );
      case CliInstallState.installed:
        actionButton = ORButton(
          label: s.cliRemove,
          variant: ORButtonVariant.secondary,
          size: ORButtonSize.small,
          onPressed: _busy
              ? null
              : () => unawaited(_run(CliInstaller.uninstall, s.cliRemovedToast)),
        );
      case CliInstallState.conflict:
      case CliInstallState.unavailable:
        actionButton = null;
    }

    return ORListRow(
      title: s.cliTool,
      subtitle: subtitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (binPath != null) ...[
            ORIconButton(
              icon: Icons.copy_rounded,
              tooltip: s.cliCopyPath,
              size: 28,
              onPressed: () => unawaited(_copyPath(binPath)),
            ),
            if (actionButton != null) const SizedBox(width: ORSpace.xs),
          ],
          ?actionButton,
        ],
      ),
    );
  }
}
