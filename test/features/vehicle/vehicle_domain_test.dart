import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/constants/storage_keys.dart';
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/vehicle/data/datasources/vehicle_catalogue_parser.dart';
import 'package:veltrix/features/vehicle/data/repositories/local_vehicle_profile_repository.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_catalogue.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/garage_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/my_vehicle_cubit.dart';

import '../../helpers/mocks.dart';
import '../../helpers/vehicle_fakes.dart';

void main() {
  group('bundled catalogue', () {
    test('parses with nothing skipped, and every generation has paints', () {
      final skipped = <String>[];
      final catalogue = VehicleCatalogueParser(onSkipped: skipped.add).parse(
        // Re-read through the parser with a reporter attached.
        bundledCatalogueJson(),
      );
      expect(skipped, isEmpty);
      expect(catalogue.makes, isNotEmpty);
      for (final make in catalogue.makes) {
        for (final model in make.models) {
          for (final generation in model.generations) {
            expect(generation.paints, isNotEmpty, reason: '${generation.id} has no paints');
            expect(generation.variants, isNotEmpty, reason: '${generation.id} has no variants');
          }
        }
      }
    });

    test('ids are unique where they are looked up', () {
      final catalogue = bundledCatalogue();
      final makeIds = catalogue.makes.map((m) => m.id).toList();
      expect(makeIds.toSet(), hasLength(makeIds.length));
      for (final make in catalogue.makes) {
        final modelIds = make.models.map((m) => m.id).toList();
        expect(modelIds.toSet(), hasLength(modelIds.length), reason: make.id);
        for (final model in make.models) {
          for (final generation in model.generations) {
            final paintIds = generation.paints.map((p) => p.id).toList();
            expect(paintIds.toSet(), hasLength(paintIds.length), reason: generation.id);
          }
        }
      }
    });
  });

  group('parser', () {
    test('skips broken entries instead of failing', () {
      final skipped = <String>[];
      final catalogue = VehicleCatalogueParser(onSkipped: skipped.add).parse({
        'palettes': {
          'p': [
            {'id': 'red', 'name': 'Red', 'argb': '#B3202A'},
            {'id': 'bad', 'name': 'Bad', 'argb': 'nope'},
          ],
        },
        'makes': [
          {'id': 'x', 'name': 'X'}, // no models
          {
            'id': 'acme',
            'name': 'Acme',
            'models': [
              {
                'id': 'one',
                'name': 'One',
                'generations': [
                  {'id': 'g2', 'yearFrom': 2020, 'bodyStyle': 'hovercraft', 'palette': 'p'},
                  {'id': 'g1', 'yearFrom': 2010, 'yearTo': 2019, 'bodyStyle': 'sedan'},
                  {'id': 'bad', 'yearFrom': 2019, 'yearTo': 2001},
                ],
              },
            ],
          },
        ],
      });
      expect(catalogue.makes.single.id, 'acme');
      final generations = catalogue.makes.single.models.single.generations;
      expect(generations.map((g) => g.id), ['g1', 'g2'], reason: 'sorted oldest first');
      expect(generations.last.bodyStyle, VehicleBodyStyle.hatchback, reason: 'unknown style');
      expect(generations.last.paints.single.argb, 0xFFB3202A);
      expect(skipped, hasLength(3));
    });

    test('a document without makes is rejected', () {
      expect(() => const VehicleCatalogueParser().parse({}), throwsFormatException);
    });
  });

  group('model years', () {
    const old = VehicleGeneration(
      id: 'a1',
      label: '1st',
      yearFrom: 2011,
      yearTo: 2021,
      bodyStyle: VehicleBodyStyle.hatchback,
    );
    const current = VehicleGeneration(
      id: 'a2',
      label: '2nd',
      yearFrom: 2021,
      bodyStyle: VehicleBodyStyle.hatchback,
    );
    const model = VehicleModel(id: 'a', name: 'A', generations: [old, current]);

    test('lists each year once, newest first, open generations to today', () {
      final years = model.years(2026);
      expect(years.first, 2026);
      expect(years.last, 2011);
      expect(years.where((y) => y == 2021), hasLength(1));
    });

    test('a changeover year resolves to the newer generation', () {
      expect(model.generationFor(2021, 2026), current);
      expect(model.generationFor(2015, 2026), old);
      expect(model.generationFor(2009, 2026), isNull);
    });
  });

  group('VehicleProfile.resolve', () {
    final catalogue = bundledCatalogue();

    test('resolves ids and drops an unknown variant', () {
      const profile = VehicleProfile(
        makeId: 'toyota',
        modelId: 'aqua',
        year: 2013,
        variantId: 'gone',
        paintId: 'super-red-v',
      );
      final vehicle = profile.resolve(catalogue, currentYear: 2026)!;
      expect(vehicle.title, 'Toyota Aqua');
      expect(vehicle.titleWithYears, 'Toyota Aqua (2011–2014)');
      expect(vehicle.generation.id, 'aqua-1');
      expect(vehicle.variant, isNull);
      expect(vehicle.paint?.name, 'Super Red V');
      expect(vehicle.model.image?.base, 'assets/cars/toyota_aqua_base.png');
      expect(vehicle.model.image?.paintMask, 'assets/cars/toyota_aqua_paint.png');
    });

    test('a custom colour replaces the catalogue paint and is named by its hex', () {
      const profile = VehicleProfile(
        makeId: 'toyota',
        modelId: 'aqua',
        year: 2013,
        paintId: 'super-red-v',
        customArgb: 0xFF1A2B3C,
        finish: PaintFinish.matte,
      );
      final vehicle = profile.resolve(catalogue, currentYear: 2026)!;
      expect(vehicle.paint, isNull);
      expect(vehicle.bodyArgb, 0xFF1A2B3C);
      expect(vehicle.paintName, 'Custom #1A2B3C');
      expect(vehicle.finish, PaintFinish.matte);
    });

    test('a vehicle removed from the catalogue does not resolve', () {
      const profile = VehicleProfile(makeId: 'toyota', modelId: 'gone', year: 2013);
      expect(profile.resolve(catalogue, currentYear: 2026), isNull);
    });
  });

  group('LocalVehicleProfileRepository', () {
    test('saves, reads back, notifies and clears', () async {
      final store = SharedPreferencesKeyValueStore(await inMemoryPreferences());
      final repository = LocalVehicleProfileRepository(store, MockAppLogger());
      const profile = VehicleProfile(
        makeId: 'honda',
        modelId: 'vezel',
        year: 2019,
        paintId: 'blue',
        finish: PaintFinish.metallic,
        photoPath: '/p.jpg',
      );
      final seen = <VehicleProfile?>[];
      final subscription = repository.watch().listen(seen.add);
      await pumpEventQueue();

      expect((await repository.save(profile)).isSuccess, isTrue);
      expect(repository.current, profile);
      expect(store.readJson(StorageKeys.vehicleProfile), {
        'make': 'honda',
        'model': 'vezel',
        'year': 2019,
        'paint': 'blue',
        'photo': '/p.jpg',
        'finish': 'metallic',
      });
      expect((await repository.clear()).isSuccess, isTrue);
      expect(repository.current, isNull);
      await pumpEventQueue();
      expect(seen, [null, profile, null]);
      await subscription.cancel();
    });

    test('unreadable data means no vehicle', () async {
      final store = SharedPreferencesKeyValueStore(
        await inMemoryPreferences({StorageKeys.vehicleProfile: '{"make": 3}'}),
      );
      expect(LocalVehicleProfileRepository(store, MockAppLogger()).current, isNull);
    });
  });

  group('GarageCubit', () {
    late FakeVehicleProfileRepository profiles;
    late FakeVehiclePhotoRepository photos;
    late GarageCubit cubit;

    Future<GarageCubit> build([VehicleProfile? saved]) async {
      profiles = FakeVehicleProfileRepository(saved);
      photos = FakeVehiclePhotoRepository();
      cubit = GarageCubit(FakeVehicleCatalogueRepository(), profiles, photos);
      addTearDown(cubit.close);
      await cubit.load();
      return cubit;
    }

    test('an empty garage has nothing to save', () async {
      await build();
      expect(cubit.state.status, GarageStatus.ready);
      expect(cubit.state.preview, isNull);
      expect(cubit.state.canSave, isFalse);
    });

    test('choosing a model picks its newest year and first paint', () async {
      await build();
      cubit.selectModel('toyota', 'raize');
      final state = cubit.state;
      expect(state.draft.year, state.currentYear, reason: 'still sold');
      expect(state.paint?.name, 'White / Black Roof');
      expect(state.variant, isNull, reason: 'two variants: the user picks');
      expect(state.canSave, isTrue);
      cubit.selectModel('toyota', 'aqua');
      expect(cubit.state.draft.year, 2014);
      expect(cubit.state.variant?.name, '1.5 Hybrid', reason: 'only variant');
    });

    test('changing year keeps the paint and variant', () async {
      await build();
      cubit
        ..selectModel('honda', 'vezel-hybrid')
        ..selectPaint('milano-red')
        ..selectVariant('hybrid-4wd')
        ..selectYear(2016);
      expect(cubit.state.draft.year, 2016);
      expect(cubit.state.draft.paintId, 'milano-red');
      expect(cubit.state.draft.variantId, 'hybrid-4wd');
    });

    test('choosing another model resets the paint and clears a custom colour', () async {
      await build();
      cubit
        ..selectModel('toyota', 'aqua')
        ..selectPaint('super-red-v')
        ..selectCustomColour(0xFF123456)
        ..selectFinish(PaintFinish.matte)
        ..selectModel('honda', 'vezel-hybrid');
      expect(cubit.state.paint?.name, 'White Orchid Pearl');
      expect(cubit.state.draft.customArgb, isNull);
      expect(cubit.state.draft.finish, PaintFinish.matte, reason: 'finish is kept');
    });

    test('a custom colour is cleared by picking a paint', () async {
      await build();
      cubit
        ..selectModel('toyota', 'aqua')
        ..selectCustomColour(0x00123456);
      expect(cubit.state.draft.customArgb, 0xFF123456, reason: 'made opaque');
      expect(cubit.state.preview?.paintName, 'Custom #123456');
      cubit.selectPaint('blue-metallic');
      expect(cubit.state.draft.customArgb, isNull);
      expect(cubit.state.preview?.paintName, 'Blue Metallic');
    });

    test('save persists the draft and is then clean', () async {
      await build();
      cubit
        ..selectModel('honda', 'vezel-hybrid', year: 2018)
        ..selectPaint('morpho-blue-pearl')
        ..selectFinish(PaintFinish.metallic);
      expect(await cubit.save(), isTrue);
      expect(profiles.saves.single.paintId, 'morpho-blue-pearl');
      expect(profiles.saves.single.finish, PaintFinish.metallic);
      expect(cubit.state.isDirty, isFalse);
      expect(cubit.state.notice, GarageNotice.saved);
    });

    test('a failed save keeps the draft and reports it', () async {
      await build();
      cubit.selectModel('honda', 'vezel-hybrid');
      profiles.failWrites = true;
      expect(await cubit.save(), isFalse);
      expect(cubit.state.isDirty, isTrue);
      expect(cubit.state.notice, GarageNotice.saveFailed);
    });

    test('discard returns to the saved vehicle', () async {
      await build(const VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2022));
      expect(cubit.state.saved, isNotNull);
      cubit.selectPaint('fiery-red');
      expect(cubit.state.isDirty, isTrue);
      await cubit.discardChanges();
      expect(cubit.state.isDirty, isFalse);
      expect(cubit.state.draft.modelId, 'raize');
    });

    test('photo: picked, cancelled, replaced and removed', () async {
      await build();
      cubit.selectModel('toyota', 'vitz-hybrid');
      await cubit.pickPhoto();
      expect(cubit.state.draft.photoPath, '/app/vehicle_photos/one.jpg');
      expect(cubit.state.preview?.usesPhoto, isTrue);

      photos.nextPick = const Success(null);
      await cubit.pickPhoto();
      expect(cubit.state.draft.photoPath, '/app/vehicle_photos/one.jpg', reason: 'cancel');

      photos.nextPick = const Success('/app/vehicle_photos/two.jpg');
      await cubit.pickPhoto();
      expect(photos.discarded, ['/app/vehicle_photos/one.jpg'], reason: 'unsaved replaced');

      await cubit.removePhoto();
      expect(cubit.state.draft.photoPath, isNull);
      expect(photos.discarded, contains('/app/vehicle_photos/two.jpg'));
    });

    test('a saved photo is only deleted once a save stops using it', () async {
      await build(
        const VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2022, photoPath: '/s.jpg'),
      );
      await cubit.removePhoto();
      expect(photos.discarded, isEmpty);
      await cubit.save();
      expect(photos.discarded, ['/s.jpg']);
    });

    test('reset empties the garage and deletes photos', () async {
      await build(
        const VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2022, photoPath: '/s.jpg'),
      );
      expect(await cubit.reset(), isTrue);
      expect(profiles.clears, 1);
      expect(cubit.state.saved, isNull);
      expect(cubit.state.preview, isNull);
      expect(photos.discarded, ['/s.jpg']);
    });

    test('an unknown saved vehicle opens as an empty garage', () async {
      await build(const VehicleProfile(makeId: 'nope', modelId: 'x', year: 2020));
      expect(cubit.state.saved, isNull);
      expect(cubit.state.preview, isNull);
    });

    test('a catalogue that fails to load is reported', () async {
      final catalogue = FakeVehicleCatalogueRepository()..fail = true;
      cubit = GarageCubit(catalogue, FakeVehicleProfileRepository(), FakeVehiclePhotoRepository());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, GarageStatus.unavailable);
    });
  });

  group('MyVehicleCubit (app-wide)', () {
    const raize = VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2022);

    test('refresh retries a catalogue that failed to load', () async {
      final catalogue = FakeVehicleCatalogueRepository()..fail = true;
      final cubit = MyVehicleCubit(catalogue, FakeVehicleProfileRepository(raize));
      addTearDown(cubit.close);
      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.vehicle, isNull, reason: 'no catalogue to resolve against');

      catalogue.fail = false;
      await cubit.refresh();
      expect(cubit.state.vehicle?.model.name, 'Raize');

      await cubit.refresh();
      expect(catalogue.loads, 2, reason: 'a loaded catalogue is not reloaded');
    });

    test('refresh re-resolves for a new year', () async {
      var now = DateTime(2026, 12, 31, 23, 59);
      final cubit = MyVehicleCubit(
        FakeVehicleCatalogueRepository(),
        // A model year that only becomes valid in 2027.
        FakeVehicleProfileRepository(
          const VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2027),
        ),
        now: () => now,
      );
      addTearDown(cubit.close);
      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state.vehicle, isNull);

      now = DateTime(2027, 1, 1, 0, 1);
      await cubit.refresh();
      expect(cubit.state.vehicle?.year, 2027);
    });

    test('start and refresh together load the catalogue once', () async {
      final catalogue = FakeVehicleCatalogueRepository();
      final cubit = MyVehicleCubit(catalogue, FakeVehicleProfileRepository(raize));
      addTearDown(cubit.close);
      await Future.wait([cubit.start(), cubit.refresh()]);
      expect(catalogue.loads, 1);
    });
  });
}
