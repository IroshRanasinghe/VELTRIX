import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Row and control widgets shared by every Settings pane (spec §5.4,
/// mockups 17–24: `.set` rows, `.seg` segments and state pills).

/// A titled row in a settings panel: title and muted subtitle on the left,
/// [trailing] on the right. The whole row is the touch target.
class _SettingsRowFrame extends StatelessWidget {
  const _SettingsRowFrame({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    return Material(
      color: colors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: text.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An on/off setting. Tapping anywhere on the row toggles it; a `null`
/// [onChanged] disables it.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return MergeSemantics(
      child: _SettingsRowFrame(
        title: title,
        subtitle: subtitle,
        onTap: onChanged == null ? null : () => onChanged(!value),
        trailing: Switch(value: value, onChanged: onChanged),
      ),
    );
  }
}

/// A row that opens something: another screen, a picker or an app.
/// [trailing] defaults to a chevron; a `null` [onTap] disables it.
class SettingsNavRow extends StatelessWidget {
  const SettingsNavRow({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: _SettingsRowFrame(
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing:
          trailing ?? Icon(Icons.chevron_right_rounded, color: context.colors.onSurfaceVariant),
    ),
  );
}

/// A labelled single-choice segment (mockup `.seg`). Values in [disabled]
/// are shown dimmed and can't be picked; [disabledReason] says why, under
/// the segment. Wraps onto more lines when the pane is narrow.
class SettingsSegment<T> extends StatelessWidget {
  const SettingsSegment({
    required this.label,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.disabled = const {},
    this.disabledReason,
    super.key,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T>? onChanged;
  final Set<T> disabled;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final reason = disabledReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SettingsSectionLabel(label),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Wrap(
              spacing: AppSpacing.xxs,
              runSpacing: AppSpacing.xxs,
              children: [
                for (final value in values)
                  _SegmentOption(
                    label: labelOf(value),
                    selected: value == selected,
                    onTap: onChanged == null || disabled.contains(value)
                        ? null
                        : () => onChanged!(value),
                  ),
              ],
            ),
          ),
        ),
        if (disabled.isNotEmpty && reason != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            reason,
            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null || selected;
    final foreground = selected ? colors.onPrimary : colors.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Material(
        type: selected ? MaterialType.canvas : MaterialType.transparency,
        color: selected ? colors.primary : null,
        borderRadius: AppRadius.mdAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
              minWidth: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Center(
                widthFactor: 1,
                child: Opacity(
                  opacity: enabled ? 1 : 0.45,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase section label (mockup `.label`).
class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.textStyles.labelSmall?.copyWith(
      color: context.colors.onSurfaceVariant,
      letterSpacing: 1.6,
    ),
  );
}

/// Tone of a [StatusPill].
enum PillTone { ok, warn, error, neutral }

/// A short state label such as `NOT AVAILABLE`, `NOT SET UP` or
/// `CONNECTED` (spec §7). Informational, not a button.
class StatusPill extends StatelessWidget {
  const StatusPill({required this.text, this.tone = PillTone.neutral, super.key});

  final String text;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final foreground = switch (tone) {
      PillTone.ok => semantic.success,
      PillTone.warn => semantic.warning,
      PillTone.error => semantic.danger,
      PillTone.neutral => colors.onSurface,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
