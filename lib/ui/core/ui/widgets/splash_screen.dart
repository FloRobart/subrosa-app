import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';

/// Shown while the configured file is looked up at startup.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: LoadingWidget());
  }
}
