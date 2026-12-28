import 'package:flutter/material.dart'; // Text, Column, CustomPaint, Canvas...

import '../theme/app_theme.dart'; // AppColors.mint: lon al mint (app_theme bta3 Hamdi)

/// "FinTrack" wordmark with a hand-drawn underline.
//da al logo: kelmet "FinTrack" (Fin b lon al text, Track b lon mint) we ta7taha 5at m3wag zy al 2alam
class BrandLogo extends StatelessWidget { //stateless 3shan bey3rd bs, mfesh state
  const BrandLogo({super.key, this.size = 28}); //size optional, default 28

  final double size; //7agm al font, we kol 7aga tanya (al 5at, al msafa) btkbar m3ah

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface; //lon al text mn al theme: eswed fel light, abyad fel dark
    return Column( //al kelma fo2 we al 5at ta7t
      mainAxisSize: MainAxisSize.min, //al column yakhod a2al msa7a bs, msh al shasha kolaha
      children: [
        Text.rich( //Text.rich = text feh agza2 b styles mo5talfa
          TextSpan(
            children: [
              TextSpan(text: 'Fin', style: TextStyle(color: ink)), //"Fin" b lon al text (ink)
              const TextSpan(text: 'Track', style: TextStyle(color: AppColors.mint)), //"Track" b lon mint
            ],
          ),
          textDirection: TextDirection.ltr, //dayman mn al shmal lel yemeen, 7ata law al app arabic, 3shan al esm english
          style: TextStyle( //style mshtrak lel kelma kolaha
            fontSize: size, //7agm al font
            fontWeight: FontWeight.w800, //bold awy
            letterSpacing: -0.5, //al 7roof 2orayba mn b3d shwaya
            height: 1, //mfesh msafa zyada fo2 we ta7t al satr
          ),
        ),
        SizedBox(height: size * 0.15), //msafa s8yra ben al kelma we al 5at
        Swoosh(width: size * 3.6, color: ink), //al 5at al m3wag, 3ardo 3.6 mn 7agm al font
      ],
    );
  }
}

/// Curved underline used under the logo and highlighted words.
//al 5at al m3wag: by3ml mesa7a we yedy al rasm lel painter
class Swoosh extends StatelessWidget {
  const Swoosh({
    super.key,
    required this.width, //lazem: 3ard al 5at
    required this.color, //lazem: lono
    this.strokeWidth = 2.2, //te5ano, default 2.2
  });

  final double width; //al 3ard
  final Color color; //al lon
  final double strokeWidth; //te5n al 5at

  @override
  Widget build(BuildContext context) => CustomPaint( //CustomPaint = mesa7a narsm fe7a b eedena
    size: Size(width, width * 0.08 + strokeWidth * 2), //3ard al mesa7a = width, tolha s8eer (3la ad al te3wega + te5n al 5at)
    painter: _SwooshPainter(color, strokeWidth), //al class al hayrsm
  );
}

//al class al bey3ml al rasm nfso 3la al canvas
class _SwooshPainter extends CustomPainter { //CustomPainter = class btrsm b Canvas
  _SwooshPainter(this.color, this.strokeWidth); //bakhod al lon we al te5n

  final Color color; //lon al 5at
  final double strokeWidth; //te5n al 5at

  @override
  void paint(Canvas canvas, Size size) { //Flutter bynadeha 3shan nrsm. canvas = al wara2a, size = 7agmaha
    final paint = Paint() //Paint = al 2alam: lono we te5no we shaklo
      ..color = color //lon al 2alam
      ..strokeWidth = strokeWidth //te5n al 2alam
      ..style = PaintingStyle.stroke //nrsm 5at bs, msh shakl mlyan
      ..strokeCap = StrokeCap.round; //atraf al 5at mdawara
    final path = Path() //Path = al tare2 al al 2alam hymshy feh
      ..moveTo(strokeWidth, size.height * 0.75) //nbda2 mn al shmal, ta7t shwaya (75% mn al tool)
      ..quadraticBezierTo( //5at m3wag (curve) le 7ad no2ta
        size.width * 0.45, //no2tet al shad: fel nos ta2reeban...
        size.height * 0.05, //...we fo2 5ales, 3shan al 5at yeteleb le fo2
        size.width - strokeWidth, //no2tet al nehaya: 3la al yemeen
        size.height * 0.55, //fel nos ta2reeban
      );
    canvas.drawPath(path, paint); //arsm al tare2 bel 2alam 3la al wara2a
  }

  @override
  bool shouldRepaint(_SwooshPainter old) => //Flutter bysa2al: arsm tany wla la?
  old.color != color || old.strokeWidth != strokeWidth; //arsm tany bs lw al lon aw al te5n et8yr (zy lama a8yr le dark mode)
}
