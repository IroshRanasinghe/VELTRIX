import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/responsive/responsive_layout.dart';

/// Stand-in screen for routes whose module is not built yet, and for
/// unknown routes. Keeps navigation testable end-to-end before features exist.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    required this.title,
    required this.icon,
    required this.message,
    this.badge = 'Coming soon',
    super.key,
  });

  final String title;
  final IconData icon;
  final String message;
  final String badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
      body: ResponsiveBuilder(
        builder: (context, screen) {
          // Short head-unit panels get a side-by-side layout.
          final iconSize = screen.isShortLandscape ? 56.0 : 88.0;
          final content = [
            Icon(icon, size: iconSize, color: scheme.primary),
            const SizedBox(width: AppSpacing.xl, height: AppSpacing.xl),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: screen.isShortLandscape
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(title, style: text.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                    textAlign: screen.isShortLandscape ? TextAlign.start : TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Chip(label: Text(badge)),
                ],
              ),
            ),
          ];
          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(screen.pageGutter),
              child: screen.isShortLandscape
                  ? Row(mainAxisSize: MainAxisSize.min, children: content)
                  : Column(mainAxisSize: MainAxisSize.min, children: content),
            ),
          );
        },
      ),
    );
  }
}
