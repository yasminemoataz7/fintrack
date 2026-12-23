import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shows an illustration from `assets/illustrations/`. If the image file
/// isn't there yet, draws a simple mint icon composition instead, so the
/// screen still looks finished.
///
/// To use real illustrations, download free ones (e.g. Storyset or unDraw,
/// set the colour to #22C38E), save them as PNG with the file names used
/// in the screens, and restart the app.
class Illustration extends StatelessWidget {
  const Illustration({
    super.key,
    this.asset,
    required this.icons,
    this.height = 140,
  });

  /// Optional. If it's null, the icon composition is drawn.
  final String? asset;

  /// First icon is drawn big in the middle; the rest float around it.
  final List<IconData> icons;
  final double height;

  @override
  Widget build(BuildContext context) {
    final path = asset;
    if (path == null) {
      return SizedBox(
        height: height,
        child: _IconComposition(icons: icons, height: height),
      );
    }
    return SizedBox(
      height: height,
      child: Image.asset(
        path,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _IconComposition(icons: icons, height: height),
      ),
    );
  }
}

class _IconComposition extends StatelessWidget {
  const _IconComposition({required this.icons, required this.height});

  final List<IconData> icons;
  final double height;

  static const _spots = [
    Alignment(-0.95, -0.75),
    Alignment(0.95, -0.45),
    Alignment(-0.85, 0.7),
    Alignment(0.9, 0.8),
  ];
  static const _angles = [-0.35, 0.3, 0.2, -0.25];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final circle = isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintSoft;
    return Center(
      child: SizedBox(
        width: height * 1.5,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: height * 0.85,
              height: height * 0.85,
              decoration: BoxDecoration(color: circle, shape: BoxShape.circle),
            ),
            Icon(icons.first, size: height * 0.42, color: AppColors.mint),
            for (var i = 1; i < icons.length && i <= _spots.length; i++)
              Align(
                alignment: _spots[i - 1],
                child: Transform.rotate(
                  angle: _angles[i - 1],
                  child: Container(
                    padding: EdgeInsets.all(height * 0.04),
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      borderRadius: BorderRadius.circular(height * 0.06),
                    ),
                    child: Icon(icons[i], size: height * 0.14, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
