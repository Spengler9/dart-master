import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PlatformUtils {
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static bool get isIOS => !kIsWeb && Platform.isIOS;
  static bool get isMobile => isAndroid || isIOS;
  static bool get isDesktop => !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  static bool get isWeb => kIsWeb;

  static bool isMobileLayout(BuildContext context) {
    return MediaQuery.of(context).size.width < 800;
  }

  static double getResponsivePadding(BuildContext context) {
    return isMobileLayout(context) ? 8.0 : 16.0;
  }

  static double getResponsiveFontSize(BuildContext context, double mobileSize) {
    return isMobileLayout(context) ? mobileSize : mobileSize * 1.2;
  }
}
