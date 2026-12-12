import 'package:equatable/equatable.dart';

/// The device's media volume and its Bluetooth audio outputs.
final class AudioStatus extends Equatable {
  const AudioStatus({
    required this.volume,
    required this.maxVolume,
    this.minVolume = 0,
    this.muted = false,
    this.fixed = false,
    this.bluetoothOutputs = const [],
  });

  /// Platform volume steps (Android media stream index), not a percentage.
  final int volume;
  final int minVolume;
  final int maxVolume;
  final bool muted;

  /// The volume can't be changed here (e.g. a car amplifier owns it).
  final bool fixed;

  /// Names of connected Bluetooth media outputs (speakers, headsets, cars).
  final List<String> bluetoothOutputs;

  /// 0–1 position of [volume] in its range.
  double get level {
    final range = maxVolume - minVolume;
    return range <= 0 ? 0 : ((volume - minVolume) / range).clamp(0.0, 1.0);
  }

  int get percent => (level * 100).round();
  bool get isSilent => muted || volume <= minVolume;
  bool get adjustable => !fixed && maxVolume > minVolume;
  String? get bluetoothOutput => bluetoothOutputs.isEmpty ? null : bluetoothOutputs.first;

  AudioStatus copyWith({int? volume, bool? muted}) => AudioStatus(
    volume: volume ?? this.volume,
    maxVolume: maxVolume,
    minVolume: minVolume,
    muted: muted ?? this.muted,
    fixed: fixed,
    bluetoothOutputs: bluetoothOutputs,
  );

  @override
  List<Object?> get props => [volume, minVolume, maxVolume, muted, fixed, bluetoothOutputs];
}
