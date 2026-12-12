import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/vehicle_catalogue.dart';
import '../../domain/entities/vehicle_profile.dart';
import '../../domain/repositories/vehicle_repositories.dart';

enum GarageStatus { loading, ready, unavailable }

/// One-off outcomes the page reports in a snackbar. [GarageState.noticeId]
/// changes with each, so repeating the same notice is still delivered.
enum GarageNotice { saved, saveFailed, reset, resetFailed, photoFailed, photoUnsupported }

/// The vehicle being edited. Make, model and year are chosen together from
/// the model selector; the rest refine it.
final class GarageDraft extends Equatable {
  const GarageDraft({
    this.makeId,
    this.modelId,
    this.year,
    this.variantId,
    this.paintId,
    this.customArgb,
    this.finish = PaintFinish.gloss,
    this.photoPath,
  });

  factory GarageDraft.fromProfile(VehicleProfile? profile) => profile == null
      ? const GarageDraft()
      : GarageDraft(
          makeId: profile.makeId,
          modelId: profile.modelId,
          year: profile.year,
          variantId: profile.variantId,
          paintId: profile.paintId,
          customArgb: profile.customArgb,
          finish: profile.finish,
          photoPath: profile.photoPath,
        );

  final String? makeId;
  final String? modelId;
  final int? year;
  final String? variantId;
  final String? paintId;
  final int? customArgb;
  final PaintFinish finish;
  final String? photoPath;

  VehicleProfile? toProfile() {
    if (makeId == null || modelId == null || year == null) return null;
    return VehicleProfile(
      makeId: makeId!,
      modelId: modelId!,
      year: year!,
      variantId: variantId,
      paintId: customArgb == null ? paintId : null,
      customArgb: customArgb,
      finish: finish,
      photoPath: photoPath,
    );
  }

  GarageDraft copyWith({
    String? Function()? variantId,
    String? Function()? paintId,
    int? Function()? customArgb,
    PaintFinish? finish,
    String? Function()? photoPath,
    int? year,
  }) => GarageDraft(
    makeId: makeId,
    modelId: modelId,
    year: year ?? this.year,
    variantId: variantId == null ? this.variantId : variantId(),
    paintId: paintId == null ? this.paintId : paintId(),
    customArgb: customArgb == null ? this.customArgb : customArgb(),
    finish: finish ?? this.finish,
    photoPath: photoPath == null ? this.photoPath : photoPath(),
  );

  @override
  List<Object?> get props => [
    makeId,
    modelId,
    year,
    variantId,
    paintId,
    customArgb,
    finish,
    photoPath,
  ];
}

final class GarageState extends Equatable {
  const GarageState({
    required this.currentYear,
    this.status = GarageStatus.loading,
    this.catalogue = VehicleCatalogue.empty,
    this.saved,
    this.draft = const GarageDraft(),
    this.saving = false,
    this.pickingPhoto = false,
    this.photoSupported = true,
    this.notice,
    this.noticeId = 0,
  });

  final int currentYear;
  final GarageStatus status;
  final VehicleCatalogue catalogue;

  /// The vehicle as last saved, or `null` for an empty Garage.
  final VehicleProfile? saved;
  final GarageDraft draft;
  final bool saving;
  final bool pickingPhoto;
  final bool photoSupported;
  final GarageNotice? notice;
  final int noticeId;

  VehicleMake? get make => catalogue.make(draft.makeId);
  VehicleModel? get model => make?.model(draft.modelId);
  VehicleGeneration? get generation =>
      draft.year == null ? null : model?.generationFor(draft.year!, currentYear);
  VehicleVariant? get variant => generation?.variant(draft.variantId);
  VehiclePaint? get paint => draft.customArgb != null ? null : generation?.paint(draft.paintId);
  List<int> get years => model?.years(currentYear) ?? const [];

  /// The draft as a displayable vehicle, once make, model and year are set.
  ResolvedVehicle? get preview => draft.toProfile()?.resolve(catalogue, currentYear: currentYear);

  /// The draft differs from what is saved.
  bool get isDirty => draft.toProfile() != saved;

  bool get canSave => preview != null && isDirty && !saving;

  GarageState copyWith({
    GarageStatus? status,
    VehicleCatalogue? catalogue,
    VehicleProfile? Function()? saved,
    GarageDraft? draft,
    bool? saving,
    bool? pickingPhoto,
    bool? photoSupported,
    GarageNotice? notice,
  }) => GarageState(
    currentYear: currentYear,
    status: status ?? this.status,
    catalogue: catalogue ?? this.catalogue,
    saved: saved == null ? this.saved : saved(),
    draft: draft ?? this.draft,
    saving: saving ?? this.saving,
    pickingPhoto: pickingPhoto ?? this.pickingPhoto,
    photoSupported: photoSupported ?? this.photoSupported,
    notice: notice ?? this.notice,
    noticeId: notice == null ? noticeId : noticeId + 1,
  );

  @override
  List<Object?> get props => [
    currentYear,
    status,
    catalogue,
    saved,
    draft,
    saving,
    pickingPhoto,
    photoSupported,
    notice,
    noticeId,
  ];
}

/// Drives the Garage: choosing a model, its paint and finish or the user's
/// photo, then saving or resetting. Nothing is persisted until [save].
@injectable
class GarageCubit extends Cubit<GarageState> {
  GarageCubit(this._catalogue, this._profiles, this._photos)
    : super(GarageState(currentYear: DateTime.now().year));

  final VehicleCatalogueRepository _catalogue;
  final VehicleProfileRepository _profiles;
  final VehiclePhotoRepository _photos;

  Future<void> load() async {
    emit(state.copyWith(status: GarageStatus.loading, photoSupported: _photos.isSupported));
    final result = await _catalogue.load();
    if (isClosed) return;
    final catalogue = result.valueOrNull;
    if (catalogue == null || catalogue.isEmpty) {
      emit(state.copyWith(status: GarageStatus.unavailable));
      return;
    }
    final saved = _profiles.current;
    // A saved vehicle whose catalogue entry was removed can't be shown:
    // treat the Garage as empty rather than showing a broken selection.
    final resolvable = saved?.resolve(catalogue, currentYear: state.currentYear) != null;
    emit(
      state.copyWith(
        status: GarageStatus.ready,
        catalogue: catalogue,
        saved: () => resolvable ? saved : null,
        draft: GarageDraft.fromProfile(resolvable ? saved : null),
      ),
    );
  }

  /// Picks a model, as from the model selector: its newest year, its only
  /// variant (if it has just one) and its first paint. Finish and photo
  /// are kept.
  void selectModel(String makeId, String modelId, {int? year}) {
    final model = state.catalogue.make(makeId)?.model(modelId);
    if (model == null) return;
    final chosenYear = year ?? model.years(state.currentYear).firstOrNull;
    final generation = chosenYear == null
        ? null
        : model.generationFor(chosenYear, state.currentYear);
    if (generation == null) return;
    final same = makeId == state.draft.makeId && modelId == state.draft.modelId;
    emit(
      state.copyWith(
        draft: GarageDraft(
          makeId: makeId,
          modelId: modelId,
          year: chosenYear,
          variantId: same
              ? generation.variant(state.draft.variantId)?.id ?? _onlyVariant(generation)
              : _onlyVariant(generation),
          paintId: same
              ? generation.paint(state.draft.paintId)?.id ?? generation.defaultPaint?.id
              : generation.defaultPaint?.id,
          customArgb: same ? state.draft.customArgb : null,
          finish: state.draft.finish,
          photoPath: state.draft.photoPath,
        ),
      ),
    );
  }

  /// Changes the year, keeping the variant and paint when the generation
  /// for that year offers them.
  void selectYear(int year) {
    final draft = state.draft;
    if (draft.makeId == null || draft.modelId == null || year == draft.year) return;
    selectModel(draft.makeId!, draft.modelId!, year: year);
  }

  void selectVariant(String? variantId) =>
      emit(state.copyWith(draft: state.draft.copyWith(variantId: () => variantId)));

  void selectPaint(String paintId) {
    if (state.generation?.paint(paintId) == null) return;
    emit(
      state.copyWith(
        draft: state.draft.copyWith(paintId: () => paintId, customArgb: () => null),
      ),
    );
  }

  /// "Custom colour": any opaque colour the user picks.
  void selectCustomColour(int argb) {
    if (state.preview == null) return;
    emit(state.copyWith(draft: state.draft.copyWith(customArgb: () => argb | 0xFF000000)));
  }

  void selectFinish(PaintFinish finish) =>
      emit(state.copyWith(draft: state.draft.copyWith(finish: finish)));

  Future<void> pickPhoto() async {
    if (!_photos.isSupported) {
      emit(state.copyWith(notice: GarageNotice.photoUnsupported));
      return;
    }
    if (state.pickingPhoto || state.preview == null) return;
    emit(state.copyWith(pickingPhoto: true));
    final result = await _photos.pick();
    if (isClosed) return;
    final path = result.valueOrNull;
    if (!result.isSuccess) {
      emit(state.copyWith(pickingPhoto: false, notice: GarageNotice.photoFailed));
      return;
    }
    if (path == null) {
      emit(state.copyWith(pickingPhoto: false)); // Cancelled.
      return;
    }
    final replaced = state.draft.photoPath;
    emit(state.copyWith(pickingPhoto: false, draft: state.draft.copyWith(photoPath: () => path)));
    // An unsaved photo that is replaced is no longer referenced anywhere.
    if (replaced != null && replaced != state.saved?.photoPath) await _photos.discard(replaced);
  }

  /// Back to the illustration. A saved file is kept until the change is saved.
  Future<void> removePhoto() async {
    final removed = state.draft.photoPath;
    if (removed == null) return;
    emit(state.copyWith(draft: state.draft.copyWith(photoPath: () => null)));
    if (removed != state.saved?.photoPath) await _photos.discard(removed);
  }

  Future<bool> save() async {
    final profile = state.draft.toProfile();
    if (profile == null || state.saving) return false;
    emit(state.copyWith(saving: true));
    final previousPhoto = state.saved?.photoPath;
    final result = await _profiles.save(profile);
    if (isClosed) return result.isSuccess;
    if (!result.isSuccess) {
      emit(state.copyWith(saving: false, notice: GarageNotice.saveFailed));
      return false;
    }
    emit(state.copyWith(saving: false, saved: () => profile, notice: GarageNotice.saved));
    if (previousPhoto != null && previousPhoto != profile.photoPath) {
      await _photos.discard(previousPhoto);
    }
    return true;
  }

  /// Throws away unsaved changes.
  Future<void> discardChanges() async {
    final unsavedPhoto = state.draft.photoPath;
    final saved = state.saved;
    emit(state.copyWith(draft: GarageDraft.fromProfile(saved)));
    if (unsavedPhoto != null && unsavedPhoto != saved?.photoPath) {
      await _photos.discard(unsavedPhoto);
    }
  }

  /// Forgets the saved vehicle and its photo: the Garage becomes empty and
  /// Home goes back to the generic illustration.
  Future<bool> reset() async {
    final photos = {?state.saved?.photoPath, ?state.draft.photoPath};
    final result = await _profiles.clear();
    if (isClosed) return result.isSuccess;
    if (!result.isSuccess) {
      emit(state.copyWith(notice: GarageNotice.resetFailed));
      return false;
    }
    emit(state.copyWith(saved: () => null, draft: const GarageDraft(), notice: GarageNotice.reset));
    for (final photo in photos) {
      await _photos.discard(photo);
    }
    return true;
  }

  static String? _onlyVariant(VehicleGeneration? generation) =>
      generation != null && generation.variants.length == 1 ? generation.variants.single.id : null;
}
