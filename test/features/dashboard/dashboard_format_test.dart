import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/features/dashboard/domain/entities/now_playing.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';
import 'package:veltrix/features/dashboard/presentation/formatting/dashboard_format.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/dashboard_widget_info.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';

void main() {
  final afternoon = DateTime(2026, 12, 12, 14, 5, 9);
  final midnight = DateTime(2026, 12, 12, 0, 7);

  test('time in 24-hour and 12-hour formats', () {
    expect(DashboardFormat.time(afternoon, use24Hour: true), '14:05');
    expect(DashboardFormat.time(afternoon, use24Hour: false), '2:05');
    expect(DashboardFormat.time(midnight, use24Hour: false), '12:07');
    expect(DashboardFormat.time(afternoon, use24Hour: true, seconds: true), '14:05:09');
    expect(DashboardFormat.dayPeriod(afternoon), 'PM');
    expect(DashboardFormat.dayPeriod(midnight), 'AM');
  });

  test('date long and short', () {
    expect(DashboardFormat.date(afternoon), 'Saturday, 12 December');
    expect(DashboardFormat.date(afternoon, short: true), 'Sat 12 Dec');
  });

  test('speed and distance by unit system', () {
    expect(DashboardFormat.speed(10, UnitSystem.metric), closeTo(36, 0.01));
    expect(DashboardFormat.speed(10, UnitSystem.imperial), closeTo(22.37, 0.01));
    expect(DashboardFormat.distance(12345, UnitSystem.metric), '12.3 km');
    expect(DashboardFormat.distance(160934, UnitSystem.imperial), '100 mi');
  });

  test('temperature converts to Fahrenheit for imperial', () {
    expect(DashboardFormat.temperature(20, UnitSystem.metric), '20°');
    expect(DashboardFormat.temperature(20, UnitSystem.imperial), '68°');
  });

  test('heading and cardinal direction', () {
    expect(DashboardFormat.heading(5), '005°');
    expect(DashboardFormat.cardinal(0), 'N');
    expect(DashboardFormat.cardinal(44), 'NE');
    expect(DashboardFormat.cardinal(350), 'N');
    expect(DashboardFormat.cardinal(225), 'SW');
  });

  test('trip duration', () {
    expect(DashboardFormat.duration(const Duration(minutes: 12)), '12 min');
    expect(DashboardFormat.duration(const Duration(hours: 1, minutes: 5)), '1:05');
  });

  test('vehicle battery voltage health bands', () {
    expect(VoltageHealth.of(14.1), VoltageHealth.charging);
    expect(VoltageHealth.of(12.6), VoltageHealth.good);
    expect(VoltageHealth.of(12.2), VoltageHealth.low);
    expect(VoltageHealth.of(11.8), VoltageHealth.critical);
  });

  test('now playing progress', () {
    const track = NowPlaying(
      title: 't',
      isPlaying: true,
      position: Duration(seconds: 30),
      duration: Duration(minutes: 2),
    );
    expect(track.progress, 0.25);
    expect(const NowPlaying(title: 'radio', isPlaying: true).progress, isNull);
  });

  test('shortcuts resolve module ids and skip unknown ones', () {
    final shortcuts = DashboardShortcut.resolve(['module:media', 'com.example.app', 'settings']);
    expect(shortcuts.map((s) => s.label), ['Media', 'Settings']);
    expect(shortcuts.first.route, '/media');
  });
}
