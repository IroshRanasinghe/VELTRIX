import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/media_app.dart';
import '../../domain/entities/media_session.dart';
import '../../domain/entities/recent_track.dart';
import '../../domain/media_catalog.dart';
import '../../domain/repositories/media_session_repository.dart';
import '../bloc/media_library_cubit.dart';
import '../bloc/media_player_cubit.dart';
import '../bloc/volume_cubit.dart';
import '../formatting/media_format.dart';
import 'media_common.dart';

/// One source in the compact "Sources · installed" row.
final class _Source {
  const _Source({
    required this.label,
    required this.fallback,
    required this.onTap,
    this.packageName,
    this.icon,
    this.playing = false,
  });

  final String label;
  final IconData fallback;
  final VoidCallback onTap;

  /// `null` for Bluetooth audio, which is not an app.
  final String? packageName;
  final Uint8List? icon;
  final bool playing;
}

/// The spec's "SOURCES · INSTALLED" panel: one row of 56dp app squares.
/// The preferred player wears an accent ring, sources with a session a
/// playing badge. Tapping an app that has a session shows it in the player;
/// otherwise it opens the app. Long-press makes an app the preferred player.
/// "+" opens every source, installed or not.
class MediaSourcesPanel extends StatelessWidget {
  const MediaSourcesPanel({this.header, super.key});

  /// Shown above the sources (e.g. the volume row on very short screens).
  final Widget? header;

  static const double tileSize = 56;
  static const double gap = 10;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<MediaLibraryCubit>().state;
    final sessions = context.select((MediaPlayerCubit c) => c.state.sessions);
    final bluetoothOutput = context.select((VolumeCubit c) => c.state.status?.bluetoothOutput);

    bool hasSession(bool Function(MediaSession) test) =>
        sessions.any((s) => test(s) && (s.hasTrack || s.isPlaying));

    final preferred = library.preferredPlayer;
    final inventory = library.apps;
    final bluetooth = _Source(
      label: bluetoothOutput == null ? 'Bluetooth audio' : 'Bluetooth audio · $bluetoothOutput',
      fallback: Icons.bluetooth_audio_rounded,
      playing: hasSession((s) => s.sourceKind == MediaSourceKind.bluetooth),
      onTap: () => _openBluetooth(context),
    );
    _Source appSource(MediaApp app) => _Source(
      label: app.label,
      packageName: app.packageName,
      icon: app.icon,
      fallback: MediaCatalog.fmRadioPackages.contains(app.packageName)
          ? Icons.radio_rounded
          : Icons.music_note_rounded,
      playing: hasSession((s) => s.packageName == app.packageName),
      onTap: () => _openApp(context, app),
    );
    // Only one row fits: preferred first, then whatever has a session, then
    // the spec's main sources, then the rest.
    final ordered = <_Source>[
      for (final app in [
        ?inventory.spotify,
        ?inventory.youtubeMusic,
        ?inventory.fmRadio,
        ...inventory.others,
      ])
        if (app.launchable) appSource(app),
    ];
    final mainCount = ordered.length - inventory.others.length;
    ordered.insert(mainCount.clamp(0, ordered.length), bluetooth);
    int rank(_Source source) => source.packageName != null && source.packageName == preferred
        ? 0
        : source.playing
        ? 1
        : 2;
    final sources = [
      for (final r in const [0, 1, 2]) ...ordered.where((source) => rank(source) == r),
    ];

    return MediaSurface(
      padding: const EdgeInsets.fromLTRB(18, AppSpacing.lg, 18, AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?header,
          const PanelLabel('Sources · installed'),
          const SizedBox(height: AppSpacing.md),
          if (!library.supported)
            const _SectionMessage(
              'Opening media apps and Bluetooth audio from VELTRIX works on Android.',
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                // Ring needs 5dp around a tile; keep the row inside the panel.
                final perRow = ((box.maxWidth - 10 + gap) / (tileSize + gap)).floor().clamp(2, 12);
                final shown = sources.take(perRow - 1).toList();
                return Padding(
                  padding: const EdgeInsets.all(5),
                  child: Row(
                    children: [
                      for (final source in shown) ...[
                        _SourceSquare(
                          source: source,
                          preferred: source.packageName != null && source.packageName == preferred,
                        ),
                        const SizedBox(width: gap),
                      ],
                      _SquareButton(
                        tooltip: 'All sources',
                        onTap: () => AllSourcesSheet.show(context),
                        child: Icon(
                          Icons.add_rounded,
                          size: 28,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Shows the app's session in the player, or opens the app.
  static void _openApp(BuildContext context, MediaApp app) {
    if (context.read<MediaPlayerCubit>().showApp(app.packageName)) return;
    _run(
      context,
      context.read<MediaLibraryCubit>().open(app.packageName),
      "Couldn't open ${app.label}",
    );
  }

  static void _openBluetooth(BuildContext context) {
    final player = context.read<MediaPlayerCubit>();
    for (final session in player.state.sessions) {
      if (session.sourceKind == MediaSourceKind.bluetooth &&
          (session.hasTrack || session.isPlaying)) {
        player.select(session.id);
        return;
      }
    }
    _run(
      context,
      context.read<MediaLibraryCubit>().openBluetoothSettings(),
      "Couldn't open Bluetooth settings",
    );
  }
}

class _SourceSquare extends StatelessWidget {
  const _SourceSquare({required this.source, required this.preferred});

  final _Source source;
  final bool preferred;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final states = [if (preferred) 'preferred player', if (source.playing) 'has a player'];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The ring of the spec: 3dp gap, 2dp accent line, outside the tile.
        if (preferred)
          Positioned(
            left: -5,
            top: -5,
            right: -5,
            bottom: -5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(21)),
                  border: Border.all(color: scheme.primary, width: 2),
                ),
              ),
            ),
          ),
        _SquareButton(
          tooltip: source.label,
          semanticsHint: states.isEmpty ? null : states.join(', '),
          onTap: source.onTap,
          onLongPress: source.packageName == null
              ? null
              : () => _togglePreferred(context, source, preferred: preferred),
          child: AppIconImage(icon: source.icon, fallback: source.fallback, size: 40),
        ),
        if (source.playing)
          Positioned(
            right: -4,
            bottom: -4,
            child: IgnorePointer(
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surfaceContainerLow, width: 2),
                ),
                child: Icon(Icons.graphic_eq_rounded, size: 12, color: scheme.onPrimary),
              ),
            ),
          ),
      ],
    );
  }

  static Future<void> _togglePreferred(
    BuildContext context,
    _Source source, {
    required bool preferred,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    await context.read<MediaLibraryCubit>().setPreferredPlayer(
      preferred ? null : source.packageName,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            preferred
                ? '${source.label} is no longer your preferred player'
                : '${source.label} is now your preferred player',
          ),
        ),
      );
  }
}

/// 56dp rounded square on s3 (radius 16), the spec's source tile.
class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.semanticsHint,
  });

  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? semanticsHint;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      hint: semanticsHint,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox.square(
            dimension: MediaSourcesPanel.tileSize,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

/// Every source with its real state (installed or not, connected or not)
/// and the preferred-player choice.
class AllSourcesSheet extends StatelessWidget {
  const AllSourcesSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<MediaLibraryCubit>()),
        BlocProvider.value(value: context.read<MediaPlayerCubit>()),
        BlocProvider.value(value: context.read<VolumeCubit>()),
      ],
      child: const AllSourcesSheet(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final library = context.watch<MediaLibraryCubit>().state;
    final players = [
      for (final app in [...library.apps.players, ?library.apps.fmRadio])
        if (app.launchable) app,
    ];
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          children: [
            Text('Sources', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            const MediaSourcesSection(),
            if (players.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              const PanelLabel('Preferred player'),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Opened from “Nothing playing” and marked with a ring.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final app in players)
                _PreferredTile(
                  label: app.label,
                  leading: AppIconImage(icon: app.icon, fallback: Icons.music_note_rounded),
                  selected: library.preferredPlayer == app.packageName,
                  onTap: () =>
                      context.read<MediaLibraryCubit>().setPreferredPlayer(app.packageName),
                ),
              _PreferredTile(
                label: 'No preference',
                leading: const Icon(Icons.block_rounded),
                selected: library.preferredPlayer == null,
                onTap: () => context.read<MediaLibraryCubit>().setPreferredPlayer(null),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PreferredTile extends StatelessWidget {
  const _PreferredTile({
    required this.label,
    required this.leading,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Widget leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: ListTile(
        minTileHeight: AppSpacing.minTouchTarget,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        leading: leading,
        title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Icon(
          selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Bluetooth audio, FM radio, Spotify, YouTube Music, then every other media
/// app installed. Each tile reflects the real device: installed or not,
/// connected or not.
class MediaSourcesSection extends StatelessWidget {
  const MediaSourcesSection({super.key});

  static const double _minTileWidth = 200;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<MediaLibraryCubit>().state;
    if (!library.supported) {
      return const _SectionMessage(
        'Opening media apps and Bluetooth audio from VELTRIX works on Android.',
      );
    }
    final sessions = context.select((MediaPlayerCubit c) => c.state.sessions);
    final bluetoothOutput = context.select((VolumeCubit c) => c.state.status?.bluetoothOutput);
    final apps = library.apps;
    final loaded = library.appsLoaded;

    MediaSession? sessionOf(bool Function(MediaSession) test) {
      for (final session in sessions) {
        if (test(session)) return session;
      }
      return null;
    }

    final bluetoothSession = sessionOf((s) => s.sourceKind == MediaSourceKind.bluetooth);
    final radio = apps.fmRadio;

    final tiles = <Widget>[
      _SourceTile(
        icon: Icons.bluetooth_audio_rounded,
        title: 'Bluetooth audio',
        subtitle: bluetoothSession != null
            ? (bluetoothSession.isPlaying ? 'Playing from phone' : 'Phone connected')
            : bluetoothOutput != null
            ? 'Output: $bluetoothOutput'
            : 'Not connected · Tap to pair',
        active: bluetoothSession != null || bluetoothOutput != null,
        onTap: () => bluetoothSession != null
            ? context.read<MediaPlayerCubit>().select(bluetoothSession.id)
            : _run(
                context,
                context.read<MediaLibraryCubit>().openBluetoothSettings(),
                "Couldn't open Bluetooth settings",
              ),
      ),
      _SourceTile(
        icon: Icons.radio_rounded,
        appIcon: radio?.icon,
        title: 'FM Radio',
        subtitle: radio != null
            // Most tuner apps are called "FM Radio" too: don't say it twice.
            ? (radio.label.toLowerCase() == 'fm radio' ? 'Open' : radio.label)
            : loaded
            ? 'No radio app found'
            : 'Checking…',
        active: sessionOf((s) => s.sourceKind == MediaSourceKind.radio) != null,
        onTap: radio == null ? null : () => _open(context, radio.packageName, 'FM Radio'),
      ),
      _appTile(
        context,
        loaded: loaded,
        label: 'Spotify',
        packageName: MediaCatalog.spotify,
        app: apps.spotify,
        icon: Icons.graphic_eq_rounded,
        playing: sessionOf((s) => s.packageName == MediaCatalog.spotify) != null,
      ),
      _appTile(
        context,
        loaded: loaded,
        label: 'YouTube Music',
        packageName: MediaCatalog.youtubeMusic,
        app: apps.youtubeMusic,
        icon: Icons.play_circle_fill_rounded,
        playing: sessionOf((s) => s.packageName == MediaCatalog.youtubeMusic) != null,
      ),
    ];
    final others = apps.others;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TileGrid(minTileWidth: _minTileWidth, children: tiles),
        if (others.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const PanelLabel('More media apps'),
          const SizedBox(height: AppSpacing.sm),
          _TileGrid(
            minTileWidth: _minTileWidth,
            children: [
              for (final app in others)
                _SourceTile(
                  icon: Icons.music_note_rounded,
                  appIcon: app.icon,
                  title: app.label,
                  subtitle: sessionOf((s) => s.packageName == app.packageName) != null
                      ? 'Active'
                      : 'Open',
                  active: sessionOf((s) => s.packageName == app.packageName) != null,
                  onTap: () => _open(context, app.packageName, app.label),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _appTile(
    BuildContext context, {
    required bool loaded,
    required String label,
    required String packageName,
    required MediaApp? app,
    required IconData icon,
    required bool playing,
  }) {
    final installed = app != null && app.launchable;
    return _SourceTile(
      icon: icon,
      appIcon: app?.icon,
      title: label,
      subtitle: playing
          ? 'Active'
          : installed
          ? 'Open'
          : loaded
          ? 'Not installed · Get it'
          : 'Checking…',
      active: playing,
      onTap: () => _open(context, packageName, label),
    );
  }

  /// Opens the app, or its store page when it is not installed.
  void _open(BuildContext context, String packageName, String label) =>
      _run(context, context.read<MediaLibraryCubit>().open(packageName), "Couldn't open $label");
}

/// Runs [action] and reports [failure] in a snack bar when it returns false.
void _run(BuildContext context, Future<bool> action, String failure) {
  final messenger = ScaffoldMessenger.of(context);
  unawaited(
    action.then((ok) {
      if (!ok) messenger.showSnackBar(SnackBar(content: Text(failure)));
    }),
  );
}

/// The spec's "RECENTLY PLAYED" panel: tracks the user played for a while,
/// newest first, as 58dp rows. Tapping one asks its app to play it again.
///
/// [scrollable] lists the rows in their own scroll view filling the panel
/// (landscape column); otherwise the panel takes its natural height (inside
/// the portrait page scroll).
class RecentTracksPanel extends StatelessWidget {
  const RecentTracksPanel({this.scrollable = true, super.key});

  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<MediaLibraryCubit>().state;
    final recents = library.recents;
    final rows = [
      for (final track in recents)
        _RecentRow(track: track, appIcon: library.apps.find(track.packageName)?.icon),
    ];
    final header = SizedBox(
      height: 40,
      child: Row(
        children: [
          const Expanded(child: PanelLabel('Recently played')),
          if (recents.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => _confirmClear(context),
              child: const Text('Clear'),
            ),
        ],
      ),
    );
    const empty = _SectionMessage(
      'Songs you listen to for a while appear here, from any app or Bluetooth.',
    );
    const inset = EdgeInsets.symmetric(horizontal: 10);
    final paddedHeader = Padding(padding: inset, child: header);
    final body = <Widget>[
      if (recents.isEmpty) const Padding(padding: inset, child: empty) else ...rows,
    ];
    return MediaSurface(
      padding: const EdgeInsets.fromLTRB(10, AppSpacing.md, 10, AppSpacing.md),
      child: !scrollable
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [paddedHeader, ...body],
            )
          : LayoutBuilder(
              // Keep the header (and Clear) in place unless the panel is too
              // short for it; then everything scrolls together.
              builder: (context, box) => box.maxHeight >= 120
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        paddedHeader,
                        Expanded(
                          child: ListView(padding: EdgeInsets.zero, children: body),
                        ),
                      ],
                    )
                  : ListView(padding: EdgeInsets.zero, children: [paddedHeader, ...body]),
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final cubit = context.read<MediaLibraryCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear recently played?'),
        content: const Text('This removes your listening history from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear')),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.clearHistory();
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.track, required this.appIcon});

  final RecentTrack track;
  final Uint8List? appIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final subtitle = [?track.artist, track.appName].join(' · ');
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      button: true,
      hint: 'Play again in ${track.appName}',
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        onTap: () => _replay(context),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(58, 46 * textScale)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: AppSpacing.xs),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                  ),
                  alignment: Alignment.center,
                  child: AppIconImage(
                    icon: appIcon,
                    fallback: MediaFormat.sourceIcon(track.sourceKind),
                    size: 30,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge,
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _replay(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await context.read<MediaLibraryCubit>().replay(track);
    final message = switch (outcome) {
      ReplayOutcome.requested => 'Asked ${track.appName} to play “${track.title}”',
      ReplayOutcome.opened => 'Opened ${track.appName}: pick the track there',
      ReplayOutcome.unavailable => "${track.appName} isn't available on this device",
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.appIcon,
    this.active = false,
  });

  final IconData icon;
  final Uint8List? appIcon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Currently playing or connected: accent outline.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: active
            ? Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.14),
                scheme.surfaceContainerHighest,
              )
            : scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: active ? scheme.primary : Colors.transparent, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Opacity(
                opacity: enabled ? 1 : 0.5,
                child: Row(
                  children: [
                    AppIconImage(icon: appIcon, fallback: icon),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(
                              color: active ? scheme.primary : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Equal-width tiles that wrap; no nested scrolling.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.minTileWidth, required this.children});

  final double minTileWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = AppSpacing.sm;
      final columns = ((box.maxWidth + gap) / (minTileWidth + gap)).floor().clamp(1, 4);
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final child in children) SizedBox(width: width, child: child)],
      );
    },
  );
}

/// The spec's panel label: 11–12sp, uppercase, wide tracking, muted.
class PanelLabel extends StatelessWidget {
  const PanelLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.labelMedium?.copyWith(
      fontSize: 12,
      letterSpacing: 1.9,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class _SectionMessage extends StatelessWidget {
  const _SectionMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}
