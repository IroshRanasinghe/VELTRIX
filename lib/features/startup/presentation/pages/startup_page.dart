import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../shared/components/veltrix_wordmark.dart';
import '../../../settings/presentation/bloc/general_settings_cubit.dart';
import '../../../settings/presentation/bloc/theme_cubit.dart';
import '../../../settings/presentation/bloc/ui_preferences_cubit.dart';
import '../bloc/startup_cubit.dart';

/// Initial loading route. Applies persisted preferences, then hands over to
/// the entry route.
class StartupPage extends StatelessWidget {
  const StartupPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<StartupCubit>()..start(), child: const StartupView());
}

class StartupView extends StatelessWidget {
  const StartupView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<StartupCubit, StartupState>(
        listenWhen: (_, current) => current is StartupReady,
        listener: (context, state) {
          if (state is StartupReady) {
            context.read<ThemeCubit>().apply(state.settings.theme);
            context.read<UiPreferencesCubit>().apply(state.settings.ui);
            context.read<GeneralSettingsCubit>().apply(state.settings.general);
            context.go(AppRoutes.home);
          }
        },
        builder: (context, state) => ResponsiveBuilder(
          builder: (context, screen) {
            final wordmarkSize = (screen.shortestSide * 0.09).clamp(28.0, 72.0);
            final status = _StartupStatus(state: state);
            return SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(screen.pageGutter),
                  // Short landscape head units: brand and status side by side.
                  child: screen.isShortLandscape
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VeltrixWordmark(fontSize: wordmarkSize, showTagline: true),
                            const SizedBox(width: AppSpacing.xxxl),
                            SizedBox(width: screen.width * 0.32, child: status),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VeltrixWordmark(fontSize: wordmarkSize, showTagline: true),
                            const SizedBox(height: AppSpacing.xxxl),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: status,
                            ),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StartupStatus extends StatelessWidget {
  const _StartupStatus({required this.state});

  final StartupState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return switch (state) {
      StartupFailed(:final failure) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, color: scheme.error, size: 40),
          const SizedBox(height: AppSpacing.md),
          Text(failure.message, style: text.bodyLarge, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => context.read<StartupCubit>().start(),
            child: const Text('Retry'),
          ),
        ],
      ),
      _ => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _progressOf(state)),
              duration: AppDurations.slow,
              builder: (_, value, _) => LinearProgressIndicator(value: value, minHeight: 4),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(_messageOf(state), style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    };
  }

  static double _progressOf(StartupState state) => switch (state) {
    StartupInProgress(:final progress) => progress,
    StartupReady() => 1,
    _ => 0,
  };

  static String _messageOf(StartupState state) => switch (state) {
    StartupInProgress(:final message) => message,
    StartupReady() => 'Ready',
    _ => 'Starting',
  };
}
