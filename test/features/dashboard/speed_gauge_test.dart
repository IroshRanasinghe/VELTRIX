import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_semantic_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cockpit/acceleration_tone.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cockpit/speed_gauge.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';

class _MockTelemetry extends MockCubit<TelemetryState> implements TelemetryCubit {}

Widget _host(Widget child, {AppThemeMode mode = AppThemeMode.automotive, double textScale = 1}) =>
    MaterialApp(
      theme: AppTheme.build(mode: mode),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: Scaffold(
        body: Center(child: SizedBox(width: 420, height: 420, child: child)),
      ),
    );

SpeedGauge _gauge({
  double? speed = 68,
  UnitSystem units = UnitSystem.metric,
  bool coloured = true,
  GaugeTone tone = GaugeTone.steady,
  double maxKmh = 200,
  double? heading,
}) => SpeedGauge(
  speedKmh: speed,
  units: units,
  coloured: coloured,
  tone: tone,
  maxKmh: maxKmh,
  headingDegrees: heading,
);

SpeedGaugePainter _painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(of: find.byType(SpeedGauge), matching: find.byType(CustomPaint)),
    )
    .map((c) => c.painter)
    .whereType<SpeedGaugePainter>()
    .single;

void main() {
  final t0 = DateTime(2026, 12, 13, 12);

  group('AccelerationTone', () {
    test('accelerating after 2 s above 1.5 m/s²', () {
      final tone = AccelerationTone();
      var result = GaugeTone.steady;
      for (var i = 0; i <= 4; i++) {
        result = tone.update(i * 1.0, t0.add(Duration(milliseconds: 500 * i))); // 2 m/s²
      }
      expect(result, GaugeTone.accelerating);
    });

    test('not accelerating before the window has elapsed', () {
      final tone = AccelerationTone();
      tone.update(0, t0);
      expect(tone.update(6, t0.add(const Duration(seconds: 1))), GaugeTone.steady);
    });

    test('brief spike does not turn amber', () {
      final tone = AccelerationTone();
      tone.update(10, t0);
      tone.update(10, t0.add(const Duration(seconds: 1)));
      expect(tone.update(16, t0.add(const Duration(milliseconds: 1500))), GaugeTone.steady);
      expect(tone.update(10, t0.add(const Duration(seconds: 2))), GaugeTone.steady);
      expect(tone.update(10, t0.add(const Duration(seconds: 3))), GaugeTone.steady);
    });

    test('gentle acceleration and braking stay steady', () {
      final tone = AccelerationTone();
      var result = GaugeTone.accelerating;
      for (var i = 0; i <= 6; i++) {
        result = tone.update(i * 0.5, t0.add(Duration(seconds: i))); // 0.5 m/s²
      }
      expect(result, GaugeTone.steady);
      for (var i = 0; i <= 4; i++) {
        result = tone.update(20 - i * 3.0, t0.add(Duration(seconds: 10 + i)));
      }
      expect(result, GaugeTone.steady);
    });

    test('a null speed resets to steady and forgets the history', () {
      final tone = AccelerationTone();
      for (var i = 0; i <= 4; i++) {
        tone.update(i * 2.0, t0.add(Duration(seconds: i)));
      }
      expect(tone.update(null, t0.add(const Duration(seconds: 5))), GaugeTone.steady);
      // Fresh history: one reading cannot be accelerating.
      expect(tone.update(30, t0.add(const Duration(seconds: 6))), GaugeTone.steady);
    });
  });

  group('SpeedGauge', () {
    testWidgets('clamps needle but shows true number', (tester) async {
      await tester.pumpWidget(_host(_gauge(speed: 190, maxKmh: 180)));
      expect(_painter(tester).fraction, 1.0);
      expect(find.text('190'), findsOneWidget);
    });

    testWidgets('clamps at the default 200 scale too', (tester) async {
      await tester.pumpWidget(_host(_gauge(speed: 210)));
      expect(_painter(tester).fraction, 1.0);
      expect(find.text('210'), findsOneWidget);
    });

    testWidgets('mid-scale speed sets the needle fraction', (tester) async {
      await tester.pumpWidget(_host(_gauge(speed: 100)));
      expect(_painter(tester).fraction, closeTo(0.5, 1e-9));
    });

    testWidgets('jitter under 3 km/h reads 0', (tester) async {
      await tester.pumpWidget(_host(_gauge(speed: 2.9)));
      expect(find.text('0'), findsOneWidget);
      expect(_painter(tester).fraction, 0);
      expect(find.bySemanticsLabel('Speed 0 km/h'), findsOneWidget);
    });

    testWidgets('no speed source shows dash and muted needle', (tester) async {
      await tester.pumpWidget(_host(_gauge(speed: null)));
      final colors = Theme.of(tester.element(find.byType(SpeedGauge))).colorScheme;
      expect(find.text('—'), findsOneWidget);
      expect(_painter(tester).fraction, 0);
      expect(_painter(tester).fillColor, isNot(colors.primary));
      expect(find.bySemanticsLabel('Speed unavailable'), findsOneWidget);
    });

    testWidgets('accelerating turns the gauge amber', (tester) async {
      await tester.pumpWidget(_host(_gauge(tone: GaugeTone.accelerating)));
      final warning = Theme.of(
        tester.element(find.byType(SpeedGauge)),
      ).extension<AppSemanticColors>()!.warning;
      expect(_painter(tester).fillColor, warning);
    });

    testWidgets('steady keeps the Ion tone', (tester) async {
      await tester.pumpWidget(_host(_gauge()));
      final scheme = Theme.of(tester.element(find.byType(SpeedGauge))).colorScheme;
      expect(_painter(tester).fillColor, scheme.primary);
    });

    testWidgets('coloured off keeps the Ion tone', (tester) async {
      await tester.pumpWidget(_host(_gauge(coloured: false, tone: GaugeTone.accelerating)));
      final scheme = Theme.of(tester.element(find.byType(SpeedGauge))).colorScheme;
      expect(_painter(tester).fillColor, scheme.primary);
    });

    testWidgets('mph scale tops at 110', (tester) async {
      await tester.pumpWidget(_host(_gauge(speed: 110 * 1.609344, units: UnitSystem.imperial)));
      expect(_painter(tester).scaleMax, 110);
      expect(_painter(tester).fraction, closeTo(1.0, 1e-9));
      expect(find.text('110'), findsWidgets);
      expect(find.text('MPH · GPS'), findsOneWidget);
      await tester.pumpWidget(_host(_gauge(speed: 200, units: UnitSystem.imperial)));
      expect(_painter(tester).fraction, 1.0);
      expect(find.bySemanticsLabel('Speed 124 mph'), findsOneWidget);
    });

    testWidgets('heading pill shows only with a heading', (tester) async {
      await tester.pumpWidget(_host(_gauge(heading: 42)));
      expect(find.text('NE 42°'), findsOneWidget);
      expect(find.text('KM/H · GPS'), findsOneWidget);
      await tester.pumpWidget(_host(_gauge()));
      expect(find.textContaining('°'), findsNothing);
    });

    for (final mode in AppThemeMode.values) {
      testWidgets('lays out in ${mode.name} at 1.3x text without overflow', (tester) async {
        await tester.pumpWidget(_host(_gauge(heading: 300), mode: mode, textScale: 1.3));
        expect(tester.takeException(), isNull);
        expect(find.text('68'), findsOneWidget);
        await tester.pumpWidget(_host(_gauge(speed: null), mode: mode, textScale: 1.3));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('TelemetrySpeedGauge', () {
    late _MockTelemetry cubit;
    late StreamController<TelemetryState> states;
    late DateTime clock;

    TelemetryState at(double mps) => TelemetryState(
      availability: LocationAvailability.available,
      fix: fixAt(t0, speedMps: 0),
      speedMps: mps,
      headingDegrees: 90,
    );

    Widget app({bool coloured = true}) => _host(
      BlocProvider<TelemetryCubit>.value(
        value: cubit,
        child: TelemetrySpeedGauge(units: UnitSystem.metric, coloured: coloured, now: () => clock),
      ),
    );

    Color warning(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(SpeedGauge))).extension<AppSemanticColors>()!.warning;

    Future<void> accelerate(WidgetTester tester) async {
      for (var i = 1; i <= 4; i++) {
        clock = t0.add(Duration(milliseconds: 500 * i));
        states.add(at(i * 1.0));
        await tester.pump();
        await tester.pump();
      }
    }

    setUp(() {
      cubit = _MockTelemetry();
      states = StreamController<TelemetryState>.broadcast();
      clock = t0;
      whenListen(cubit, states.stream, initialState: at(0));
    });
    tearDown(() => states.close());

    testWidgets('shows the cubit speed and heading, and goes amber after 2 s of acceleration', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      expect(find.text('0'), findsOneWidget);
      expect(find.text('E 90°'), findsOneWidget);
      await accelerate(tester);
      expect(find.text('14'), findsOneWidget); // 4 m/s = 14.4 km/h
      expect(_painter(tester).fillColor, warning(tester));
    });

    testWidgets('rebuilding the parent without a new reading does not change the tone', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await accelerate(tester);
      expect(_painter(tester).fillColor, warning(tester));
      // Setting changes rebuild the wrapper; later clock times must not matter.
      clock = t0.add(const Duration(milliseconds: 2900));
      await tester.pumpWidget(app(coloured: false));
      await tester.pumpWidget(app());
      expect(_painter(tester).fillColor, warning(tester));
    });

    testWidgets('readings stopping returns the tone to steady', (tester) async {
      await tester.pumpWidget(app());
      await accelerate(tester);
      expect(_painter(tester).fillColor, warning(tester));
      await tester.pump(const Duration(seconds: 3));
      final scheme = Theme.of(tester.element(find.byType(SpeedGauge))).colorScheme;
      expect(_painter(tester).fillColor, scheme.primary);
    });

    testWidgets('no fix shows the dash and no heading pill', (tester) async {
      whenListen(
        cubit,
        states.stream,
        initialState: const TelemetryState(
          availability: LocationAvailability.denied,
          headingDegrees: 90,
        ),
      );
      await tester.pumpWidget(app());
      expect(find.text('—'), findsOneWidget);
      expect(find.textContaining('°'), findsNothing);
    });
  });

  testWidgets('heading just under 360 never prints N 360', (tester) async {
    await tester.pumpWidget(_host(_gauge(heading: 359.6)));
    expect(find.text('N 0°'), findsOneWidget);
  });
}
