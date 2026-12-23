import 'package:flutter/material.dart';

import '../../../core/widgets/brand_logo.dart';

/// Shown for a moment while the saved session is restored.
/// The router moves on by itself.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,//ashan column ybaa ad chirldern my3rdsh
          children: [
            BrandLogo(size: 34),
            SizedBox(height: 32),
            SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),//thickness of the loading circle
            ),
          ],
        ),
      ),
    );
  }
}
