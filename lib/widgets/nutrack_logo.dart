import 'package:flutter/material.dart';

import 'nutrack_logo_data.dart';

/// Warna logo NuTrack.
class NuTrackLogoColors {
  /// Hijau muda huruf N (dari prototype Figma).
  static const Color light = Color(0xFF76C04B);

  /// Hijau tua: kaki N, kubus, teks, dan latar penuh.
  /// Sama dengan warna halaman login.
  static const Color dark = Color.fromRGBO(49, 92, 77, 1);
}

/// Rasio lebar : tinggi kotak logo (N + kubus).
const double kNuTrackLogoAspect = kLogoW / kLogoH;

/// Path tertutup halus (Catmull-Rom -> Bezier) dari titik [x0,y0,x1,y1,...].
Path _smoothPath(List<double> p) {
  final n = p.length ~/ 2;
  Offset pt(int i) {
    final k = ((i % n) + n) % n;
    return Offset(p[k * 2], p[k * 2 + 1]);
  }

  final path = Path()..moveTo(pt(0).dx, pt(0).dy);
  for (var i = 0; i < n; i++) {
    final p0 = pt(i - 1), p1 = pt(i), p2 = pt(i + 1), p3 = pt(i + 2);
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path..close();
}

Path _polyPath(List<double> p) {
  final path = Path()..moveTo(p[0], p[1]);
  for (var i = 2; i < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  return path..close();
}

final Path _nPath = _smoothPath(kNPts);
final Path _legPath = _smoothPath(kLegPts);
final Path _cubePath = _polyPath(kCubePts);
final List<Path> _facePaths = kFacePts.map(_polyPath).toList();

/// Menggambar huruf "N" (hijau muda + kaki hijau tua), tanpa kubus.
class NuTrackNPainter extends CustomPainter {
  const NuTrackNPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kLogoW, size.height / kLogoH);
    canvas.drawPath(
      _nPath,
      Paint()
        ..color = NuTrackLogoColors.light
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      _legPath,
      Paint()
        ..color = NuTrackLogoColors.dark
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Menggambar kubus (posisi mendarat di kanan atas N).
class NuTrackCubePainter extends CustomPainter {
  /// 1 = tiga sisi putih terlihat, 0 = kubus hijau polos.
  final double faceOpacity;

  const NuTrackCubePainter({this.faceOpacity = 1});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kLogoW, size.height / kLogoH);
    canvas.drawPath(
      _cubePath,
      Paint()
        ..color = NuTrackLogoColors.dark
        ..isAntiAlias = true,
    );
    final a = faceOpacity.clamp(0.0, 1.0);
    if (a > 0) {
      final white = Paint()
        ..color = Colors.white.withOpacity(a)
        ..isAntiAlias = true;
      for (final f in _facePaths) {
        canvas.drawPath(f, white);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NuTrackCubePainter old) =>
      old.faceOpacity != faceOpacity;
}

/// Logo NuTrack statis (N + kubus) untuk header, dll.
/// Contoh: `const NuTrackLogoMark(width: 30)`
class NuTrackLogoMark extends StatelessWidget {
  final double width;

  const NuTrackLogoMark({super.key, this.width = 40});

  @override
  Widget build(BuildContext context) {
    final height = width / kNuTrackLogoAspect;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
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
