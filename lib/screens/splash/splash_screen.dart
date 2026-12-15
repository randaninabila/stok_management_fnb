import 'package:flutter/material.dart';

import '../../widgets/nutrack_logo.dart';
import '../../widgets/nutrack_logo_data.dart';
import '../auth/auth_wrapper.dart';

/// Splash NuTrack, disamakan frame-by-frame dengan video prototype Figma.
///
/// Timeline (detik):
///  0.02-0.80  kubus jatuh dari atas, sedikit berputar, mendarat di N
///  1.20-1.60  logo mengecil
///  2.20-2.64  logo geser ke kiri
///  3.44-4.17  teks "utrack" masuk dari kanan layar
///  4.57-4.97  zoom ke kubus sampai layar penuh hijau
///  lalu       fade ke halaman login (latarnya hijau yang sama)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const double _totalSeconds = 5.0;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (_totalSeconds * 1000).round()),
    );
    _controller.forward().whenComplete(_goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const AuthWrapper(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => SizedBox.expand(
          child: CustomPaint(
            painter: _SplashPainter(_controller.value * _totalSeconds),
          ),
        ),
      ),
    );
  }
}

/// Seluruh ukuran di bawah dalam "pt" pada layar desain 402 x 874
/// (ukuran frame iPhone di Figma), lalu diskalakan ke layar sebenarnya.
class _SplashPainter extends CustomPainter {
  final double t; // detik

  _SplashPainter(this.t);

  static const double _dw = 402, _dh = 874;

  // Lebar logo (N + kubus) saat besar dan saat sudah mengecil.
  static const double _bigW = 218.2, _smallW = 122.2;
  // Pusat logo.
  static const double _cxStart = 219.4;
  static const double _cyBig = 435.3, _cySmall = 444.5;
  static const double _slideDx = -101;
  // Kubus jatuh dari ketinggian ini (pt, saat logo besar).
  static const double _fallDist = 411;

  // Teks "utrack".
  static const double _textLeft = 169.4, _textWidth = 181;
  static const double _textBaseline = 485.9, _fontSize = 57;

  double _p(double a, double b, Curve c) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / _dw;
    double px(double x) => x * k + (size.width - _dw * k) / 2;
    double py(double y) => (y - _dh / 2) * k + size.height / 2;

    final fall = _p(0.02, 0.80, Curves.easeOutCubic);
    final shrink = _p(1.20, 1.60, Curves.easeOutQuad);
    final slide = _p(2.20, 2.64, Curves.easeInOut);
    final text = _p(3.44, 4.17, Curves.easeOutQuart);
    final zoomT = ((t - 4.57) / 0.40).clamp(0.0, 1.0);
    final zoom = zoomT; // di video zoom-nya hampir linear

    final w = (_bigW + (_smallW - _bigW) * shrink) * k;
    final h = w / kNuTrackLogoAspect;
    final cx = px(_cxStart + _slideDx * slide);
    final cy = py(_cyBig + (_cySmall - _cyBig) * shrink);
    final origin = Offset(cx - w / 2, cy - h / 2);
    final u = w / kLogoW; // satuan desain -> px

    // Zoom seluruh adegan ke pusat kubus.
    final cubeCenter = origin + Offset(kCubeCx * u, kCubeCy * u);
    canvas.save();
    final z = 1 + 70 * zoom;
    canvas.translate(cubeCenter.dx, cubeCenter.dy);
    canvas.scale(z);
    canvas.translate(-cubeCenter.dx, -cubeCenter.dy);

    // N.
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    const NuTrackNPainter().paint(canvas, Size(w, h));
    canvas.restore();

    // Kubus (jatuh + berputar sedikit).
    final dy = -_fallDist * k * (1 - fall);
    final rot = 0.22 * (1 - fall);
    canvas.save();
    canvas.translate(cubeCenter.dx, cubeCenter.dy + dy);
    canvas.rotate(rot);
    canvas.translate(-cubeCenter.dx, -cubeCenter.dy);
    canvas.translate(origin.dx, origin.dy);
    NuTrackCubePainter(
      faceOpacity: (1 - (zoomT - 0.5) / 0.3).clamp(0.0, 1.0),
    ).paint(canvas, Size(w, h));
    canvas.restore();

    // Teks "utrack" masuk dari kanan layar.
    if (text > 0) {
      final fs = _fontSize * k;
      TextPainter make(double ls) => TextPainter(
            text: TextSpan(
              text: 'utrack',
              style: TextStyle(
                color: NuTrackLogoColors.dark,
                fontSize: fs,
                fontWeight: FontWeight.w800,
                letterSpacing: ls,
                height: 1,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
      // Samakan lebar teks dengan video lewat letter-spacing.
      final natural = make(0).width;
      final ls = ((_textWidth * k - natural) / 5).clamp(-2.0 * k, 4.0 * k);
      final tp = make(ls);
      final finalX = px(_textLeft);
      final x = size.width + (finalX - size.width) * text;
      final top = py(_textBaseline) -
          tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      tp.paint(canvas, Offset(x, top));
    }
    canvas.restore();

    // Penutup hijau penuh di akhir zoom.
    final cover = ((zoomT - 0.75) / 0.2).clamp(0.0, 1.0);
    if (cover > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = NuTrackLogoColors.dark.withOpacity(cover),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplashPainter old) => old.t != t;
}
