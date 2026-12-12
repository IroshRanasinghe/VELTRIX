import 'package:flutter/material.dart';

import '../../app/theme/app_semantic_colors.dart';
import '../responsive/screen_info.dart';

extension BuildContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;
  AppSemanticColors get semanticColors => Theme.of(this).extension<AppSemanticColors>()!;

  /// Whole-window screen info. Inside nested layouts prefer `ResponsiveBuilder`.
  ScreenInfo get screen => ScreenInfo.of(this);
}
