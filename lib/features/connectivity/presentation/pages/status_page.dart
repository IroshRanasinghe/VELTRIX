import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../settings/presentation/widgets/settings_rows.dart';
import '../../domain/entities/source_status.dart';
import '../bloc/device_status_cubit.dart';
import '../formatting/status_format.dart';
import '../widgets/status_card.dart';
import '../widgets/status_common.dart';

/// Vehicle & device status (spec §7, mockup 11): every source and why it
/// is or isn't available. Reads the app-wide [DeviceStatusCubit].
class StatusPage extends StatelessWidget {
  const StatusPage({super.key});

  /// Mockup grid: 16 px padding, 14 px gaps.
  static const double _padding = AppSpacing.lg;
  static const double _gap = AppSpacing.md + AppSpacing.xxs;

  /// Below this row height (scaled with the text) the cards hug their
  /// content and the grid scrolls.
  static const double _minFillRowHeight = 260;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DeviceStatusCubit>().state;
    final semantic = context.semanticColors;
    final live = state.availableCount;
    final total = state.sources.length;
    final dot = live == total
        ? semantic.success
        : live == 0
        ? semantic.danger
        : semantic.warning;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            StatusHeader(
              title: 'Status',
              onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
              trailing: DotChip(text: StatusFormat.available(live, total), dotColor: dot),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => _grid(context, state, constraints),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, DeviceStatusState state, BoxConstraints constraints) {
    // Columns follow the grid's own width class (not the window's).
    final columns = switch (Breakpoints.widthClassOf(constraints.maxWidth - 2 * _padding)) {
      WindowSizeClass.compact => 1,
      WindowSizeClass.medium => 2,
      _ => 3,
    };
    final rows = (state.sources.length / columns).ceil();
    final rowHeight = (constraints.maxHeight - 2 * _padding - (rows - 1) * _gap) / rows;
    final fill = rowHeight >= MediaQuery.textScalerOf(context).scale(_minFillRowHeight);

    final rowWidgets = <Widget>[
      for (var r = 0; r < rows; r++)
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var c = 0; c < columns; c++) ...[
              if (c > 0) const SizedBox(width: _gap),
              Expanded(
                child: r * columns + c < state.sources.length
                    ? _card(context, state, state.sources[r * columns + c], fill: fill)
                    : const SizedBox(),
              ),
            ],
          ],
        ),
    ];

    if (fill) {
      return Padding(
        padding: const EdgeInsets.all(_padding),
        child: Column(
          children: [
            for (final (i, row) in rowWidgets.indexed) ...[
              if (i > 0) const SizedBox(height: _gap),
              Expanded(child: row),
            ],
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(_padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rowWidgets.indexed) ...[
            if (i > 0) const SizedBox(height: _gap),
            IntrinsicHeight(child: row),
          ],
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    DeviceStatusState state,
    SourceStatus status, {
    required bool fill,
  }) {
    final cubit = context.read<DeviceStatusCubit>();
    final lastFix = state.lastFixAt;
    return StatusCard(
      status: status,
      fill: fill,
      extraLine: status.source == StatusSource.gps && status.isLive && lastFix != null
          ? SecondTicker(
              builder: (context, now) => Text(
                'Fix ${StatusFormat.fixAge(now.difference(lastFix))}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            )
          : null,
      action: switch (status.source) {
        StatusSource.gps => switch (status.state) {
          SourceState.denied || SourceState.offline => _ActionPill(
            label: 'Location settings ›',
            onOpen: cubit.openLocationSettings,
          ),
          SourceState.unavailable => null,
          _ => SettingsPillButton(
            label: 'GPS details ›',
            onPressed: () => context.push(AppRoutes.gpsStatus),
          ),
        },
        StatusSource.bluetooth
            when cubit.canOpenConnectivitySettings && status.state != SourceState.unavailable =>
          _ActionPill(label: 'Bluetooth settings ›', onOpen: cubit.openBluetoothSettings),
        StatusSource.network when cubit.canOpenConnectivitySettings => _ActionPill(
          label: 'Wi-Fi settings ›',
          onOpen: cubit.openWifiSettings,
        ),
        _ => null,
      },
    );
  }
}

/// A pill that opens a system settings screen, and says so when the
/// device has none.
class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.label, required this.onOpen});

  final String label;
  final Future<bool> Function() onOpen;

  @override
  Widget build(BuildContext context) =>
      SettingsPillButton(label: label, onPressed: () => unawaited(_open(context)));

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await onOpen();
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text("This device didn't open that settings screen.")),
      );
    }
  }
}
