import 'package:flutter/material.dart'; // widgets: Stack, Icon, Container...

import '../theme/app_theme.dart'; // AppColors: al mint colors (app_theme bta3 Hamdi)

/// Draws a simple mint icon picture: one big icon in the middle and small
/// tilted ones around it. Used on the welcome screen.
//da al soura al fel welcome screen: icon kbeer fel nos we icons s8yra 7waleh. mfesh sowar (shelna al assets)
class Illustration extends StatelessWidget { //stateless 3shan bterssm bs, mfesh state
  const Illustration({
    super.key,
    required this.icons, //lazem: list al icons al htrsm
    this.height = 140, //al tool, default 140
  });

  /// First icon is drawn big in the middle; the rest float around it.
  final List<IconData> icons; //awel icon kbeer fel nos, al ba2y s8yreen 7waleh
  final double height; //al tool

  @override
  Widget build(BuildContext context) {
    return SizedBox( //box b tool sabt
      height: height,
      child: _IconComposition(icons: icons, height: height), //arsm al icons
    );
  }
}

//class private (_) btrsm al icons nfsaha
class _IconComposition extends StatelessWidget {
  const _IconComposition({required this.icons, required this.height});

  final List<IconData> icons; //al icons
  final double height; //al tool, kol al a7gam mtnasba m3ah

  static const _spots = [ //amaken al icons al s8yra (-1 shmal/fo2, 1 yemeen/ta7t)
    Alignment(-0.95, -0.75), //fo2 shmal
    Alignment(0.95, -0.45), //fo2 yemeen
    Alignment(-0.85, 0.7), //ta7t shmal
    Alignment(0.9, 0.8), //ta7t yemeen
  ];
  static const _angles = [-0.35, 0.3, 0.2, -0.25]; //mayla kol icon (radians) 3shan tban tayra

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark; //dark mode wla la?
    final circle = isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintSoft; //lon al dayra: fel dark mint 5afeef, fel light mintSoft
    return Center( //fel nos
      child: SizedBox(
        width: height * 1.5, //al 3ard = 1.5 mn al tool
        height: height,
        child: Stack( //Stack = 7agat fo2 b3d
          alignment: Alignment.center, //kolohom fel nos by default
          children: [
            Container( //1. al dayra al wara
              width: height * 0.85,
              height: height * 0.85,
              decoration: BoxDecoration(color: circle, shape: BoxShape.circle), //dayra b lon circle
            ),
            Icon(icons.first, size: height * 0.42, color: AppColors.mint), //2. awel icon kbeer fel nos
            for (var i = 1; i < icons.length && i <= _spots.length; i++) //3. al icons al ba2ya (max 4 3shan 4 amaken bs)
              Align( //7oto fe makano
                alignment: _spots[i - 1], //al makan rakam i-1
                child: Transform.rotate( //mayelo
                  angle: _angles[i - 1], //b zawyto
                  child: Container( //morab3 mint
                    padding: EdgeInsets.all(height * 0.04), //msafa gowa
                    decoration: BoxDecoration(
                      color: AppColors.mint, //lon mint
                      borderRadius: BorderRadius.circular(height * 0.06), //zwaya mdawara
                    ),
                    child: Icon(icons[i], size: height * 0.14, color: Colors.white), //icon abyad s8eer gowah
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
