import '../../../../core/utils/result.dart';

/// The user's Media Center choices, kept on this device.
abstract interface class MediaPreferencesRepository {
  /// Package of the player opened from "Nothing playing" and marked in the
  /// sources list; `null` when the user hasn't picked one.
  String? get preferredPlayer;

  /// Saves [packageName] as the preferred player (`null` clears it).
  Future<Result<void>> setPreferredPlayer(String? packageName);
}
