import 'package:flutter/material.dart';

/// Colors telling the state of something, the same in every theme. The errors have the
/// `error` color of the theme. A single green or orange cannot be read on both black and
/// white: each brightness has its own.
class StatusColors {
  const StatusColors._({
    required this.success,
    required this.warning,
    required this.info,
  });

  static const StatusColors dark = StatusColors._(
    success: Color(0xFF5FD38D),
    warning: Color(0xFFF2B84B),
    info: Color(0xFF8CB8FF),
  );

  static const StatusColors light = StatusColors._(
    success: Color(0xFF1A7F37),
    warning: Color(0xFF8A5A00),
    info: Color(0xFF1D4E89),
  );

  final Color success;
  final Color warning;
  final Color info;

  static StatusColors of(BuildContext context) {
    return forBrightness(Theme.of(context).brightness);
  }

  static StatusColors forBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }
}
