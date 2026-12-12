import 'package:flutter/material.dart';

import '../../../../app/theme/app_component_styles.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/components/moving_lock.dart';
import '../../domain/entities/vehicle_catalogue.dart';
import '../bloc/garage_cubit.dart';
import 'garage_sections.dart';
import 'vehicle_artwork.dart';

/// What the catalogue picker returns.
typedef CatalogueChoice = ({String makeId, String modelId, int year, String? variantId});

/// Widest the catalogue dialog grows on landscape screens.
const double _dialogMaxWidth = 560;

/// The model selector's catalogue: search every model, then its year and
/// variant. A centred dialog on wide landscape screens, a sheet otherwise.
Future<CatalogueChoice?> pickCatalogueModel(BuildContext context, GarageState state) {
  final size = MediaQuery.sizeOf(context);
  final body = PopWhenMoving(child: _CataloguePicker(state: state));
  if (size.width >= 720 && size.width > size.height) {
    return showDialog<CatalogueChoice>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.xl),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _dialogMaxWidth, maxHeight: size.height * 0.9),
          child: body,
        ),
      ),
    );
  }
  return showModalBottomSheet<CatalogueChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: BoxConstraints(maxWidth: _dialogMaxWidth + 80, maxHeight: size.height * 0.88),
    builder: (_) => body,
  );
}

enum _Step { model, year, variant }

class _CataloguePicker extends StatefulWidget {
  const _CataloguePicker({required this.state});

  final GarageState state;

  @override
  State<_CataloguePicker> createState() => _CataloguePickerState();
}

class _CataloguePickerState extends State<_CataloguePicker> {
  final _search = TextEditingController();
  var _step = _Step.model;
  VehicleMake? _make;
  VehicleModel? _model;
  int? _year;

  int get _currentYear => widget.state.currentYear;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _chooseModel(VehicleMake make, VehicleModel model) {
    setState(() {
      _make = make;
      _model = model;
    });
    final years = model.years(_currentYear);
    if (years.length == 1) {
      _chooseYear(years.single);
    } else {
      setState(() => _step = _Step.year);
    }
  }

  void _chooseYear(int year) {
    _year = year;
    final generation = _model!.generationFor(year, _currentYear);
    if (generation == null || generation.variants.length < 2) {
      _finish(generation?.variants.firstOrNull?.id);
    } else {
      setState(() => _step = _Step.variant);
    }
  }

  void _finish(String? variantId) => Navigator.of(context).pop<CatalogueChoice>((
    makeId: _make!.id,
    modelId: _model!.id,
    year: _year!,
    variantId: variantId,
  ));

  @override
  Widget build(BuildContext context) {
    final title = switch (_step) {
      _Step.model => 'Car model',
      _Step.year => '${_make!.name} ${_model!.name} · year',
      _Step.variant => '${_make!.name} ${_model!.name} $_year · variant',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.md, AppSpacing.sm, 0),
          child: Row(
            children: [
              if (_step != _Step.model)
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => setState(
                    () => _step = _step == _Step.variant && _model!.years(_currentYear).length > 1
                        ? _Step.year
                        : _Step.model,
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                )
              else
                const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Flexible(
          child: switch (_step) {
            _Step.model => _modelList(context),
            _Step.year => _yearGrid(context),
            _Step.variant => _variantList(context),
          },
        ),
      ],
    );
  }

  Widget _modelList(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final draft = widget.state.draft;
    final groups = [
      for (final make in widget.state.catalogue.makes)
        (
          make,
          [
            for (final model in make.models)
              if (query.isEmpty || '${make.name} ${model.name}'.toLowerCase().contains(query))
                model,
          ],
        ),
    ].where((group) => group.$2.isNotEmpty).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: AppInputStyles.search(hint: 'Search make or model'),
          ),
        ),
        Flexible(
          child: groups.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    'No model matches "${_search.text.trim()}".',
                    textAlign: TextAlign.center,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    0,
                    AppSpacing.sm,
                    AppSpacing.lg,
                  ),
                  children: [
                    for (final (make, models) in groups) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.md,
                          AppSpacing.md,
                          AppSpacing.xs,
                        ),
                        child: Text(
                          make.name.toUpperCase(),
                          style: context.textStyles.labelSmall?.copyWith(
                            letterSpacing: 1.8,
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      for (final model in models)
                        _Row(
                          leading: SizedBox(
                            width: 80,
                            child: AspectRatio(
                              aspectRatio: GarageMetrics.carAspect,
                              child: VehicleArtwork(
                                bodyStyle: model.latest!.bodyStyle,
                                image: model.image,
                                paint: model.latest!.defaultPaint == null
                                    ? null
                                    : Color(model.latest!.defaultPaint!.argb),
                                showPlatform: false,
                              ),
                            ),
                          ),
                          title: '${make.name} ${model.name}',
                          subtitle: model.yearsLabel,
                          selected: make.id == draft.makeId && model.id == draft.modelId,
                          onTap: () => _chooseModel(make, model),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _yearGrid(BuildContext context) {
    final model = _model!;
    final colors = context.colors;
    final selectedYear = model.id == widget.state.draft.modelId ? widget.state.draft.year : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final generation in model.generations.reversed) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
              child: Text(
                '${generation.label} · ${generation.yearsLabel}'.toUpperCase(),
                style: context.textStyles.labelSmall?.copyWith(
                  letterSpacing: 1.4,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final year in generation.years(_currentYear))
                  if (model.generationFor(year, _currentYear) == generation)
                    _YearChip(
                      year: year,
                      selected: year == selectedYear,
                      onTap: () => _chooseYear(year),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _variantList(BuildContext context) {
    final generation = _model!.generationFor(_year!, _currentYear)!;
    final draft = widget.state.draft;
    final current = draft.modelId == _model!.id ? draft.variantId : null;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
      ),
      children: [
        for (final variant in generation.variants)
          _Row(
            title: variant.name,
            subtitle: variant.description,
            selected: variant.id == current,
            onTap: () => _finish(variant.id),
          ),
        _Row(
          title: 'Not specified',
          subtitle: 'Skip the variant',
          selected: false,
          onTap: () => _finish(null),
        ),
      ],
    );
  }
}

/// A catalogue row, 56 dp or taller.
class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      child: Material(
        color: colors.primary.withValues(alpha: selected ? 0.12 : 0),
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: AppSpacing.md)],
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: selected ? colors.primary : null,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (selected) Icon(Icons.check_rounded, color: colors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _YearChip extends StatelessWidget {
  const _YearChip({required this.year, required this.selected, required this.onTap});

  final int year;
  final bool selected;
  final VoidCallback onTap;

  /// Fits four to a row in a phone sheet.
  static const double width = 88;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
        ),
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: AppSpacing.minTouchTarget,
            child: Center(
              child: Text(
                '$year',
                style: context.textStyles.titleMedium?.copyWith(
                  color: selected ? colors.onPrimary : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
