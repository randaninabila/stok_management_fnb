import 'package:flutter/material.dart';

/// Warna logo NuTrack.
class NuTrackLogoColors {
  static const Color light = Color(0xFF76C04B);
  static const Color dark = Color(0xFF185E29);
}

/// Rasio lebar : tinggi kotak logo (780 x 660).
const double kNuTrackLogoAspect = 780 / 660;

/// Menggambar huruf "N" (tanpa kubus).
class NuTrackNPainter extends CustomPainter {
  const NuTrackNPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 780, size.height / 660);

    final light = Paint()
      ..color = NuTrackLogoColors.light
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final dark = Paint()
      ..color = NuTrackLogoColors.dark
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Badan N berwarna hijau muda.
    final n = Path()
      ..moveTo(75, 215)
      ..cubicTo(75, 145, 115, 110, 165, 112)
      ..cubicTo(215, 115, 250, 150, 300, 200)
      ..lineTo(600, 380)
      ..lineTo(600, 520)
      ..cubicTo(600, 572, 560, 606, 515, 600)
      ..cubicTo(470, 595, 440, 560, 400, 520)
      ..lineTo(235, 395)
      ..lineTo(75, 395)
      ..close();
    canvas.drawPath(n, light);

    // Kaki kiri hijau tua.
    canvas.drawRRect(
      RRect.fromLTRBR(75, 310, 225, 602, const Radius.circular(75)),
      dark,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Menggambar kubus (kotak) di kanan atas huruf N.
class NuTrackCubePainter extends CustomPainter {
  const NuTrackCubePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 780, size.height / 660);

    final dark = Paint()
      ..color = NuTrackLogoColors.dark
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final darkStroke = Paint()
      ..color = NuTrackLogoColors.dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final white = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final hex = Path()
      ..moveTo(400, 78)
      ..lineTo(585, 92)
      ..lineTo(698, 222)
      ..lineTo(618, 362)
      ..lineTo(440, 355)
      ..lineTo(332, 215)
      ..close();
    canvas.drawPath(hex, dark);
    canvas.drawPath(hex, darkStroke);

    // Tiga sisi putih kubus.
    final top = Path()
      ..moveTo(432, 105)
      ..lineTo(590, 115)
      ..lineTo(605, 148)
      ..lineTo(455, 138)
      ..close();
    final mid = Path()
      ..moveTo(500, 198)
      ..lineTo(645, 190)
      ..lineTo(657, 212)
      ..lineTo(520, 226)
      ..close();
    final bottom = Path()
      ..moveTo(550, 255)
      ..lineTo(655, 252)
      ..lineTo(618, 340)
      ..lineTo(486, 345)
      ..close();
    canvas.drawPath(top, white);
    canvas.drawPath(mid, white);
    canvas.drawPath(bottom, white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo NuTrack (N + kubus) siap pakai, mis. untuk header.
class NuTrackLogoMark extends StatelessWidget {
  final double width;

  const NuTrackLogoMark({super.key, this.width = 32});

  @override
  Widget build(BuildContext context) {
    final height = width / kNuTrackLogoAspect;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          CustomPaint(
            size: Size(width, height),
            painter: const NuTrackNPainter(),
          ),
          CustomPaint(
            size: Size(width, height),
            painter: const NuTrackCubePainter(),
          ),
        ],
      ),
    );
  }
}
