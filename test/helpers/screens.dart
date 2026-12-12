import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Phones, tablets and head units every media screen must fit.
const mediaScreens = {
  'phone portrait 390x844': Size(390, 844),
  'small phone 375x667': Size(375, 667),
  'phone landscape 844x390': Size(844, 390),
  'tablet portrait 820x1180': Size(820, 1180),
  'iPad landscape 1180x820': Size(1180, 820),
  'iPad Pro portrait 1024x1366': Size(1024, 1366),
  'head unit 800x480': Size(800, 480),
  'head unit 1024x600': Size(1024, 600),
  'head unit 1280x480': Size(1280, 480),
  'head unit 1280x720': Size(1280, 720),
  'head unit 1440x540': Size(1440, 540),
  'head unit 1920x720': Size(1920, 720),
  'POS 1024x768': Size(1024, 768),
  'POS portrait 768x1024': Size(768, 1024),
  'laptop 1440x900': Size(1440, 900),
  'desktop 1920x1080': Size(1920, 1080),
  'monitor 2560x1440': Size(2560, 1440),
};

/// Sets the test view to [size] logical pixels (DPR 1) for this test.
void setMediaScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
