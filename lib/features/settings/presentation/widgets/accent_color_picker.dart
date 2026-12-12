import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/models/theme_options.dart';

class AccentColorPicker extends StatelessWidget {
  const AccentColorPicker({required this.selected, required this.onSelected, super.key});

  final AccentColorOption selected;
  final ValueChanged<AccentColorOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        for (final option in AccentColorOption.values)
          Semantics(
            label: '${option.label} accent',
            selected: option == selected,
            button: true,
            child: InkResponse(
              onTap: () => onSelected(option),
              radius: AppSpacing.minTouchTarget / 2,
              child: AnimatedContainer(
                duration: AppDurations.fast,
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: Color(option.argb),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: option == selected ? onSurface : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: option == selected
                    ? const Icon(Icons.check_rounded, color: Colors.black)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
