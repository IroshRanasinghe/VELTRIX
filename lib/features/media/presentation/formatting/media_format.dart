import 'package:flutter/material.dart';

import '../../domain/entities/media_session.dart';
import '../../domain/media_catalog.dart';

abstract final class MediaFormat {
  /// `3:07`, or `1:02:45` past an hour.
  static String playbackTime(Duration value) {
    final total = value.inSeconds.abs();
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = (total % 60).toString().padLeft(2, '0');
    return hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds'
        : '$minutes:$seconds';
  }

  /// "Just now", "5 min ago", "3 h ago", "Yesterday", "4 days ago", "12 Dec".
  static String timeAgo(DateTime then, DateTime now) {
    final elapsed = now.difference(then);
    if (elapsed.inMinutes < 1) return 'Just now';
    if (elapsed.inHours < 1) return '${elapsed.inMinutes} min ago';
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(then.year, then.month, then.day);
    final days = today.difference(day).inDays;
    if (days == 0) return '${elapsed.inHours} h ago';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    return '${then.day} ${_months[then.month - 1]}';
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];

  /// Short state label shown next to the source, or `null` when playing normally.
  static String? statusLabel(MediaSession session) => switch (session.status) {
    MediaPlaybackStatus.paused => 'Paused',
    MediaPlaybackStatus.stopped => 'Stopped',
    MediaPlaybackStatus.buffering => 'Buffering…',
    MediaPlaybackStatus.connecting => 'Connecting…',
    MediaPlaybackStatus.skipping => 'Skipping…',
    MediaPlaybackStatus.error => session.errorMessage ?? 'Playback error',
    MediaPlaybackStatus.none => null,
    MediaPlaybackStatus.playing => null,
  };

  static IconData sourceIcon(MediaSourceKind kind) => switch (kind) {
    MediaSourceKind.bluetooth => Icons.bluetooth_audio_rounded,
    MediaSourceKind.radio => Icons.radio_rounded,
    MediaSourceKind.app => Icons.music_note_rounded,
  };
}
