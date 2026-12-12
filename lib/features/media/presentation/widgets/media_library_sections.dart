import 'dart:async';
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
          const _SectionTitle('More media apps'),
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

  void _run(BuildContext context, Future<bool> action, String failure) {
    final messenger = ScaffoldMessenger.of(context);
    unawaited(
      action.then((ok) {
        if (!ok) messenger.showSnackBar(SnackBar(content: Text(failure)));
      }),
    );
  }
}

/// Tracks the user played for a while, newest first. Tapping one asks its
/// app to play it again.
class RecentTracksSection extends StatelessWidget {
  const RecentTracksSection({this.showHeader = true, super.key});

  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<MediaLibraryCubit>().state;
    final recents = library.recents;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader || recents.isNotEmpty)
          Row(
            children: [
              if (showHeader) const Expanded(child: _SectionTitle('Recently played')),
              if (!showHeader) const Spacer(),
              if (recents.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                  ),
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_sweep_rounded),
                  label: const Text('Clear'),
                ),
            ],
          ),
        if (recents.isEmpty)
          const _SectionMessage(
            'Songs you listen to for a while appear here, from any app or Bluetooth.',
          )
        else
          for (final track in recents)
            _RecentTile(
              track: track,
              appIcon: library.apps.find(track.packageName)?.icon,
              when: MediaFormat.timeAgo(track.playedAt, now),
            ),
      ],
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

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.track, required this.appIcon, required this.when});

  final RecentTrack track;
  final Uint8List? appIcon;
  final String when;

  @override
  Widget build(BuildContext context) {
    final subtitle = [?track.artist, track.appName, when].join(' · ');
    return ListTile(
      minTileHeight: 64,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      leading: AppIconImage(icon: appIcon, fallback: MediaFormat.sourceIcon(track.sourceKind)),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.play_arrow_rounded),
      onTap: () => _replay(context),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.labelMedium?.copyWith(letterSpacing: 1.4),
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
