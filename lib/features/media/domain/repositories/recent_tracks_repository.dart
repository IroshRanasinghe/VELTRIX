import '../../../../core/utils/result.dart';
import '../entities/recent_track.dart';

/// Listening history, newest first, kept on this device only.
abstract interface class RecentTracksRepository {
  /// Current history, then every change.
  Stream<List<RecentTrack>> watch();

  /// Adds [track] at the top, replacing an older entry for the same track.
  Future<Result<void>> record(RecentTrack track);
  Future<Result<void>> clear();
}
