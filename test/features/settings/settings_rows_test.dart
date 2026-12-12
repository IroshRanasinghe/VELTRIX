import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_semantic_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/features/settings/presentation/widgets/settings_rows.dart';
import 'package:veltrix/shared/models/theme_options.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.build(mode: AppThemeMode.automotive, accent: AccentColorOption.cyan),
    home: Scaffold(body: Center(child: child)),
  ),
);

double _opacityAbove(WidgetTester tester, String label) => tester
    .widget<Opacity>(find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first)
    .opacity;

void main() {
  testWidgets('SettingsSwitchRow toggles from anywhere on the row', (tester) async {
    final changes = <bool>[];
    await _pump(
      tester,
      SettingsSwitchRow(title: 'Full screen', value: true, onChanged: changes.add),
    );
    await tester.tap(find.text('Full screen'));
    await tester.tap(find.byType(Switch));
    expect(changes, [false, false]);
    expect(tester.getSize(find.byType(SettingsSwitchRow)).height, greaterThanOrEqualTo(56));
  });

  testWidgets('SettingsSegment shows the disabled reason and blocks that option', (tester) async {
    final picks = <String>[];
    await _pump(
      tester,
      SettingsSegment<String>(
        label: 'Source',
        values: const ['a', 'b'],
        selected: 'a',
        labelOf: (v) => v.toUpperCase(),
        onChanged: picks.add,
        disabled: const {'b'},
        disabledReason: 'B needs hardware',
      ),
    );
    expect(find.text('B needs hardware'), findsOneWidget);
    await tester.tap(find.text('B'), warnIfMissed: false);
    expect(picks, isEmpty);
    expect(_opacityAbove(tester, 'B'), lessThan(1));
    expect(_opacityAbove(tester, 'A'), 1);
  });

  testWidgets('SettingsSegment shows option sublabels', (tester) async {
    await _pump(
      tester,
      SettingsSegment<String>(
        label: 'Day',
        values: const ['a'],
        selected: 'a',
        labelOf: (v) => v,
        sublabelOf: (v) => 'about $v',
        onChanged: (_) {},
      ),
    );
    expect(find.text('about a'), findsOneWidget);
  });

  testWidgets('a SettingsSegment with no onChanged dims every option', (tester) async {
    await _pump(
      tester,
      SettingsSegment<String>(
        label: 'Locked',
        values: const ['a', 'b'],
        selected: 'a',
        labelOf: (v) => v.toUpperCase(),
        onChanged: null,
      ),
    );
    expect(_opacityAbove(tester, 'A'), lessThan(1));
    expect(_opacityAbove(tester, 'B'), lessThan(1));
  });

  testWidgets('StatusPill colours its text by tone', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          StatusPill(text: 'CONNECTED', tone: PillTone.ok),
          StatusPill(text: 'LOW', tone: PillTone.warn),
          StatusPill(text: 'DENIED', tone: PillTone.error),
        ],
      ),
    );
    final semantic = Theme.of(
      tester.element(find.text('CONNECTED')),
    ).extension<AppSemanticColors>()!;
    Color? colourOf(String text) => tester.widget<Text>(find.text(text)).style?.color;
    expect(colourOf('CONNECTED'), semantic.success);
    expect(colourOf('LOW'), semantic.warning);
    expect(colourOf('DENIED'), semantic.danger);
  });
}
