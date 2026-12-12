import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/driving/driving_state_cubit.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/shared/components/moving_lock.dart';

import '../../helpers/dashboard_fakes.dart';

Widget _host(DrivingStateCubit cubit, Widget child) => BlocProvider.value(
  value: cubit,
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  late FakeLocationRepository location;
  late DrivingStateCubit cubit;
  var taps = 0;

  setUp(() {
    taps = 0;
    location = FakeLocationRepository();
    cubit = DrivingStateCubit(location);
  });

  tearDown(() => location.dispose());

  Future<void> startMoving(WidgetTester tester) async {
    unawaited(cubit.start());
    await tester.pump();
    location.emit(
      LocationFix(latitude: 0, longitude: 0, timestamp: DateTime.utc(2026), speedMps: 15),
    );
    await tester.pump();
    await tester.pump();
  }

  Widget button() => ElevatedButton(onPressed: () => taps++, child: const Text('Go'));

  testWidgets('parked: child is untouched and taps work', (tester) async {
    await tester.pumpWidget(_host(cubit, MovingLock(reason: 'Why', child: button())));
    await tester.tap(find.text('Go'));
    expect(taps, 1);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
  });

  testWidgets('moving: dims, absorbs taps and announces the reason', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(cubit, MovingLock(reason: 'Why', child: button())));
    await startMoving(tester);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    expect(find.bySemanticsLabel('Locked while driving. Why'), findsOneWidget);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.45);
    await tester.tap(find.text('Go'), warnIfMissed: false);
    expect(taps, 0);
    unawaited(cubit.close());
    await tester.pump();
    handle.dispose();
  });

  testWidgets('viewOnly: still dimmed and labelled, taps keep working', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(cubit, MovingLock(reason: 'Why', viewOnly: true, child: button())),
    );
    await startMoving(tester);
    expect(find.bySemanticsLabel('Locked while driving. Why'), findsOneWidget);
    await tester.tap(find.text('Go'));
    expect(taps, 1);
    unawaited(cubit.close());
    await tester.pump();
    handle.dispose();
  });
}
