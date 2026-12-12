import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/config/app_config.dart';
import 'package:veltrix/app/demo/demo_data.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/data/demo/demo_dashboard_repositories.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/home_common.dart';
import 'package:veltrix/features/media/data/demo/demo_media_session_repository.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';

void main() {
  group('AppConfig.useDemoData', () {
    test('is off unless requested, and never in production', () {
      const base = AppConfig(environment: AppEnvironment.development, apiBaseUrl: '');
      expect(base.useDemoData, isFalse);
      const dev = AppConfig(
        environment: AppEnvironment.development,
        apiBaseUrl: '',
        demoData: true,
      );
      expect(dev.useDemoData, isTrue);
      const production = AppConfig(
        environment: AppEnvironment.production,
        apiBaseUrl: '',
        demoData: true,
      );
      expect(production.useDemoData, isFalse);
    });
  });

  group('demo repositories', () {
    test('location is always available and drives a plausible loop', () async {
      final repository = DemoLocationRepository(interval: const Duration(milliseconds: 1));
      expect(await repository.availability(), LocationAvailability.available);
      final fixes = await repository.watch().take(40).toList();
      for (final fix in fixes) {
        expect(fix.speedMps, inInclusiveRange(0, 20));
        expect(fix.accuracyMeters, isNotNull);
      }
      expect(fixes.any((f) => (f.speedMps ?? 0) > 5), isTrue);
    });

    test('power never invents a vehicle voltage', () async {
      final repository = DemoPowerRepository();
      expect(await repository.vehicleVoltage().first, isNull);
      expect((await repository.deviceBattery().first)?.levelPercent, 76);
    });

    test('weather returns a report', () async {
      final result = await DemoWeatherRepository().current(latitude: 0, longitude: 0);
      expect(result.isSuccess, isTrue);
      expect((result as Success).value, isNotNull);
    });

    test('media responds to transport commands', () async {
      final repository = DemoMediaSessionRepository();
      final snapshots = <MediaSessionsSnapshot>[];
      final subscription = repository.watch().listen(snapshots.add);
      await pumpEventQueue();
      final first = snapshots.last.primary!;
      expect(first.isPlaying, isTrue);

      await repository.send(first.id, MediaCommand.pause);
      await pumpEventQueue();
      expect(snapshots.last.primary!.isPlaying, isFalse);

      await repository.send(first.id, MediaCommand.next);
      await pumpEventQueue();
      expect(snapshots.last.primary!.title, isNot(first.title));
      await subscription.cancel();
    });
  });

  group('DemoBadge', () {
    Widget host({required bool demo}) => MaterialApp(
      theme: AppTheme.build(),
      home: DemoDataScope(
        enabled: demo,
        child: const Scaffold(body: DemoBadge()),
      ),
    );

    testWidgets('shows only while demo data is in use', (tester) async {
      await tester.pumpWidget(host(demo: false));
      expect(find.text('DEMO DATA'), findsNothing);

      await tester.pumpWidget(host(demo: true));
      expect(find.text('DEMO DATA'), findsOneWidget);
    });
  });
}
