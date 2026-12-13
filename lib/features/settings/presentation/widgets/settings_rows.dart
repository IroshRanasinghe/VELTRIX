import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/responsive/breakpoints.dart';

/// Row and control widgets shared by every Settings pane (spec §5.4,
/// mockups 17–24: `.set` rows, `.seg` segments and state pills).

/// A titled row in a settings panel (mockup `.set`): a regular 14 dp title
/// and a light 12 dp subtitle on the left, [trailing] on the right, on s2
/// with 12 dp vertical padding (about 62 dp tall with a subtitle). The
/// whole row is the touch target, never under 56 dp.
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
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: text.bodySmall?.copyWith(color: colors.onSurface),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: text.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0,
                          ),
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
/// [trailing] defaults to the mockup's small `›`; a `null` [onTap]
/// disables it.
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
          trailing ??
          ExcludeSemantics(
            child: Text(
              '›',
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
    ),
  );
}

/// A labelled single-choice segment (mockup `.seg`). [sublabelOf] adds a
/// small line under an option's label (mockup: "Auto · Sunset & sunrise").
/// Values in [disabled] are shown dimmed and can't be picked;
/// [disabledReason] says why, under the segment. [note] is a further muted
/// line under it (for example what a choice falls back to). A `null`
/// [onChanged] dims every option. Wraps onto more lines when the pane is
/// narrow.
class SettingsSegment<T> extends StatelessWidget {
  const SettingsSegment({
    required this.label,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.sublabelOf,
    this.disabled = const {},
    this.disabledReason,
    this.note,
    super.key,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T>? onChanged;
  final String? Function(T value)? sublabelOf;
  final Set<T> disabled;
  final String? disabledReason;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final reason = disabledReason;
    final notes = [if (disabled.isNotEmpty && reason != null) reason, ?note];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SettingsSectionLabel(label),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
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
                    sublabel: sublabelOf?.call(value),
                    selected: value == selected,
                    onTap: onChanged == null || disabled.contains(value)
                        ? null
                        : () => onChanged!(value),
                  ),
              ],
            ),
          ),
        ),
        for (final line in notes) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            line,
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
  const _SegmentOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.sublabel,
  });

  final String label;
  final String? sublabel;
  final bool selected;

  /// `null` when this option, or the whole segment, can't be picked: it is
  /// dimmed even when selected, so a locked segment never looks live.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final enabled = onTap != null;
    final foreground = selected ? colors.onPrimary : colors.onSurfaceVariant;
    final sublabel = this.sublabel;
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge?.copyWith(
                          color: foreground,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      if (sublabel != null)
                        Text(
                          sublabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(
                            color: foreground,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                    ],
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

/// Lays settings out in two columns on wide panes (mockups 17, 18: the
/// segment pairs and the `.set` row grid) and one column on narrow ones.
/// Decided from the pane's own width, not the screen's.
class SettingsColumns extends StatelessWidget {
  const SettingsColumns({required this.children, super.key});

  /// Cells in reading order. A `null` cell is left empty on wide panes (to
  /// place the next cell in the right column, as the mockups do) and
  /// skipped on narrow ones.
  final List<Widget?> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.md;
      if (constraints.maxWidth < Breakpoints.medium) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.nonNulls.indexed) ...[
              if (i > 0) const SizedBox(height: gap),
              child,
            ],
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i += 2) ...[
            if (i > 0) const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: children[i] ?? const SizedBox()),
                  const SizedBox(width: gap),
                  Expanded(
                    child: (i + 1 < children.length ? children[i + 1] : null) ?? const SizedBox(),
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// Small uppercase section label (mockup `.label`: regular weight, wide
/// tracking, muted).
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
      fontWeight: FontWeight.w400,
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
        color: colors.surfaceContainerHigh,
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

/// A pill-shaped action (mockups 20 and 23: "Open Garage", "Reset…"): the
/// mockup `.chip` drawn smaller than, and centred in, a 56 dp touch target
/// (drawn smaller, hit larger, like the accent chips), hugging its label.
/// The default chip is 46 dp with a 13 px label (mockup 23 "Reset…");
/// [prominent] draws it 52 dp with a 14 px label (mockup 20 "Open
/// Garage"). [foreground] tints the label (for example `danger` for a
/// destructive action); [leading] sits before it (see [SettingsPillDot]).
class SettingsPillButton extends StatelessWidget {
  const SettingsPillButton({
    required this.label,
    required this.onPressed,
    this.leading,
    this.foreground,
    this.prominent = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final Color? foreground;
  final bool prominent;

  /// Finds the drawn chip inside the target (tests).
  static const chipKey = ValueKey('settings-pill-chip');

  /// Mockup 23's "Reset…" pill is 46 dp tall; mockup 20's "Open Garage" 52.
  static const double _chipHeight = 46;
  static const double _prominentChipHeight = 52;

  /// Mockup `.chip` text: 13 px, regular weight (14 on the prominent pill,
  /// which reads larger in the mockup).
  static const double _labelSize = 13;
  static const double _prominentLabelSize = 14;

  /// Side padding of the drawn chip (mockup `.chip`: 14 px).
  static const double sidePadding = AppSpacing.md + AppSpacing.xxs;

  /// Gap between [leading] and the label (mockup `.chip`: 6 px).
  static const double leadingGap = AppSpacing.xs + AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
              minWidth: AppSpacing.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                key: chipKey,
                constraints: BoxConstraints(
                  minHeight: prominent ? _prominentChipHeight : _chipHeight,
                ),
                padding: const EdgeInsets.symmetric(horizontal: sidePadding),
                decoration: ShapeDecoration(
                  color: colors.surfaceContainerHigh,
                  shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading case final leading?) ...[
                      leading,
                      const SizedBox(width: leadingGap),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.bodySmall?.copyWith(
                          color: foreground ?? colors.onSurface,
                          fontSize: prominent ? _prominentLabelSize : _labelSize,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The ringed accent dot before a [SettingsPillButton] label (mockup 20's
/// "◉ Open Garage"): a filled dot inside a thin ring.
class SettingsPillDot extends StatelessWidget {
  const SettingsPillDot({super.key});

  /// Whole glyph (ring included) and the filled centre.
  static const double size = AppSpacing.md;
  static const double _dot = AppSpacing.xs + AppSpacing.xxs;
  static const double _ring = 1.5;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: primary, width: _ring),
      ),
      child: SizedBox.square(
        dimension: _dot,
        child: DecoratedBox(
          decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
