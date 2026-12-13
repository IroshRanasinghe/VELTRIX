import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_semantic_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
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
  testWidgets('SettingsColumns leaves a null cell empty on wide panes and skips it on narrow', (
    tester,
  ) async {
    Future<void> pumpAt(double width) => _pump(
      tester,
      SizedBox(
        width: width,
        child: const SettingsColumns(children: [null, Text('right')]),
      ),
    );
    await pumpAt(700);
    final wide = tester.getRect(find.text('right'));
    final box = tester.getRect(find.byType(SettingsColumns));
    expect(wide.left, greaterThan(box.center.dx));

    await pumpAt(400);
    expect(
      tester.getRect(find.text('right')).left,
      tester.getRect(find.byType(SettingsColumns)).left,
    );
  });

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
    // Only the selected option is bold (mockup `.seg .on`).
    FontWeight? weightOf(String t) => tester.widget<Text>(find.text(t)).style?.fontWeight;
    expect(weightOf('A'), FontWeight.w600);
    expect(weightOf('B'), FontWeight.w400);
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
    expect(tester.widget<Text>(find.text('about a')).style?.fontWeight, FontWeight.w600);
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

  testWidgets('rows use the mockup `.set` type: regular 14 title, light 12 subtitle, small ›', (
    tester,
  ) async {
    await _pump(
      tester,
      SizedBox(
        width: 500,
        child: SettingsNavRow(title: 'Privacy', subtitle: 'What stays here', onTap: () {}),
      ),
    );
    final title = tester.widget<Text>(find.text('Privacy')).style!;
    final subtitle = tester.widget<Text>(find.text('What stays here')).style!;
    expect(title.fontWeight, FontWeight.w400);
    expect(title.fontSize, 14);
    expect(subtitle.fontWeight, FontWeight.w400);
    expect(subtitle.fontSize, 12);
    expect(find.text('›'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    final height = tester.getSize(find.byType(SettingsNavRow)).height;
    expect(height, inInclusiveRange(56, 64));
  });

  testWidgets('section labels are regular weight', (tester) async {
    await _pump(tester, const SettingsSectionLabel('Accent'));
    expect(tester.widget<Text>(find.text('ACCENT')).style?.fontWeight, FontWeight.w400);
  });

  testWidgets('SettingsPillButton draws a small hugging chip on a 56 dp target', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await _pump(
      tester,
      SettingsPillButton(
        label: 'Reset…',
        leading: const SettingsPillDot(),
        onPressed: () => taps++,
      ),
    );
    final label = tester.widget<Text>(find.text('Reset…')).style!;
    expect(label.fontSize, 13);
    expect(label.fontWeight, FontWeight.w400);

    final target = tester.getSize(find.byType(SettingsPillButton));
    expect(target.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    final chip = tester.getSize(find.byKey(SettingsPillButton.chipKey));
    expect(chip.height, 46);
    // Hugs the label: padding, the dot, the gap and the label, plus the
    // 1 dp stadium border on each side.
    final text = tester.getSize(find.text('Reset…')).width;
    expect(
      chip.width,
      moreOrLessEquals(
        2 * SettingsPillButton.sidePadding +
            SettingsPillDot.size +
            SettingsPillButton.leadingGap +
            text,
        epsilon: 2,
      ),
    );

    // One button node for screen readers, not a button plus a tap target.
    expect(find.bySemanticsLabel('Reset…'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Reset…')),
      isSemantics(label: 'Reset…', isButton: true, hasTapAction: true),
    );

    await tester.tapAt(tester.getTopLeft(find.byType(SettingsPillButton)) + const Offset(30, 2));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('a prominent SettingsPillButton is 52 dp with a 14 px label (mockup 20)', (
    tester,
  ) async {
    await _pump(
      tester,
      SettingsPillButton(label: 'Open Garage', prominent: true, onPressed: () {}),
    );
    expect(tester.getSize(find.byKey(SettingsPillButton.chipKey)).height, 52);
    expect(tester.widget<Text>(find.text('Open Garage')).style?.fontSize, 14);
  });
}
