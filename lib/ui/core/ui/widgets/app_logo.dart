import 'package:flutter/material.dart';
import 'package:subrosa_app/config/assets.dart';

/// Logo of the application with rounded corners.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 5),
      child: Image.asset(
        Assets.logo192,
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
