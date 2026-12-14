import 'package:flutter/material.dart';

import '../design_system/afya_theme.dart';

/// Which picture to draw.
enum IllustrationKind { hospital, doctor, search, calendar, shield }

/// Flat vector pictures drawn in code (no image files, so nothing to download, nothing to license, and they stay
/// sharp at every size). They stand in for the photos and artwork of the design kits, in the app's palette. They are
/// decoration only and are hidden from screen readers.
class Illustration extends StatelessWidget {
  const Illustration(this.kind, {super.key, this.height});

  final IllustrationKind kind;

  /// Height in logical pixels; the width follows the picture's own proportions. Null fills the parent.
  final double? height;

  static const _ratio = {
    IllustrationKind.hospital: 320 / 220,
    IllustrationKind.doctor: 1.0,
    IllustrationKind.search: 1.25,
    IllustrationKind.calendar: 1.25,
    IllustrationKind.shield: 1.0,
  };

  @override
  Widget build(BuildContext context) {
    final painter = switch (kind) {
      IllustrationKind.hospital => const _HospitalPainter(),
      IllustrationKind.doctor => const _DoctorPainter(),
      IllustrationKind.search => const _SearchPainter(),
      IllustrationKind.calendar => const _CalendarPainter(),
      IllustrationKind.shield => const _ShieldPainter(),
    };
    final picture = AspectRatio(
      aspectRatio: _ratio[kind]!,
      child: CustomPaint(painter: painter),
    );
    return ExcludeSemantics(
      child: height == null ? picture : SizedBox(height: height, child: picture),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------
// Shared palette and helpers. Every painter draws in its own design box and is scaled to the widget size.
// ---------------------------------------------------------------------------------------------------------------

const _skin = Color(0xFFA9714B);
const _skinShade = Color(0xFF8E5A3A);
const _hair = Color(0xFF1B1B2F);
const _leaf = Color(0xFF3BB37A);
const _leafLight = Color(0xFF7AD3A1);
const _sun = Color(0xFFFFE08A);
const _paleBlue = Color(0xFFD6E4FE);
const _midBlue = Color(0xFF8DB4F8);

Paint _fill(Color c) => Paint()..color = c;

void _scaleTo(Canvas canvas, Size size, double w, double h) {
  final s = size.width / w < size.height / h ? size.width / w : size.height / h;
  canvas.translate((size.width - w * s) / 2, (size.height - h * s) / 2);
  canvas.scale(s);
}

void _rrect(Canvas canvas, Rect r, double radius, Color c) =>
    canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)), _fill(c));

void _cloud(Canvas canvas, double cx, double cy, double s, Color c) {
  final p = _fill(c);
  canvas.drawCircle(Offset(cx - 14 * s, cy + 3 * s), 9 * s, p);
  canvas.drawCircle(Offset(cx, cy - 4 * s), 13 * s, p);
  canvas.drawCircle(Offset(cx + 15 * s, cy + 2 * s), 10 * s, p);
  _rrect(canvas, Rect.fromLTWH(cx - 24 * s, cy + 2 * s, 49 * s, 11 * s), 5 * s, c);
}

void _cross(Canvas canvas, Offset c, double size, Color color) {
  final t = size / 3;
  _rrect(canvas, Rect.fromCenter(center: c, width: t, height: size), t / 4, color);
  _rrect(canvas, Rect.fromCenter(center: c, width: size, height: t), t / 4, color);
}

void _tree(Canvas canvas, double x, double groundY, double s) {
  _rrect(canvas, Rect.fromLTWH(x - 2 * s, groundY - 22 * s, 4 * s, 22 * s), 2 * s, const Color(0xFF7B5B45));
  canvas.drawCircle(Offset(x, groundY - 32 * s), 16 * s, _fill(_leaf));
  canvas.drawCircle(Offset(x - 8 * s, groundY - 26 * s), 10 * s, _fill(_leafLight));
  canvas.drawCircle(Offset(x + 9 * s, groundY - 28 * s), 9 * s, _fill(_leaf));
}

void _windows(Canvas canvas, double x, double y, int cols, int rows, double w, double h, double gap, Color c) {
  for (var r = 0; r < rows; r++) {
    for (var k = 0; k < cols; k++) {
      _rrect(canvas, Rect.fromLTWH(x + k * (w + gap), y + r * (h + gap), w, h), 2.5, c);
    }
  }
}

// ---------------------------------------------------------------------------------------------------------------
// Hospital scene (welcome). Design box 320 x 220.
// ---------------------------------------------------------------------------------------------------------------

class _HospitalPainter extends CustomPainter {
  const _HospitalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _scaleTo(canvas, size, 320, 220);

    // Sky.
    final sky = Rect.fromLTWH(0, 0, 320, 220);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFBBD6FF), Color(0xFFEAF2FE)],
        ).createShader(sky),
    );
    // Sun with a soft halo.
    canvas.drawCircle(const Offset(262, 52), 34, _fill(Colors.white.withValues(alpha: 0.4)));
    canvas.drawCircle(const Offset(262, 52), 22, _fill(_sun));
    _cloud(canvas, 64, 56, 1.0, Colors.white.withValues(alpha: 0.95));
    _cloud(canvas, 196, 34, 0.7, Colors.white.withValues(alpha: 0.9));
    _cloud(canvas, 292, 100, 0.55, Colors.white.withValues(alpha: 0.85));

    // Distant hills.
    final hills = Path()
      ..moveTo(0, 168)
      ..quadraticBezierTo(60, 130, 130, 160)
      ..quadraticBezierTo(210, 126, 320, 164)
      ..lineTo(320, 190)
      ..lineTo(0, 190)
      ..close();
    canvas.drawPath(hills, _fill(const Color(0xFFCFE0FA)));

    // Ground and the path to the door.
    canvas.drawRect(const Rect.fromLTWH(0, 176, 320, 44), _fill(const Color(0xFFB9D3F7)));
    final path = Path()
      ..moveTo(146, 176)
      ..lineTo(174, 176)
      ..lineTo(212, 220)
      ..lineTo(108, 220)
      ..close();
    canvas.drawPath(path, _fill(Colors.white.withValues(alpha: 0.85)));

    // Side wings.
    _rrect(canvas, const Rect.fromLTWH(46, 112, 62, 66), 6, const Color(0xFFF2F6FE));
    _rrect(canvas, const Rect.fromLTWH(212, 122, 62, 56), 6, const Color(0xFFF2F6FE));
    _windows(canvas, 60, 124, 2, 2, 12, 14, 8, _paleBlue);
    _windows(canvas, 222, 134, 3, 2, 12, 14, 7, _paleBlue);
    _rrect(canvas, const Rect.fromLTWH(42, 106, 70, 9), 4, _midBlue);
    _rrect(canvas, const Rect.fromLTWH(208, 116, 70, 9), 4, _midBlue);

    // Main building with a soft shadow side.
    _rrect(canvas, const Rect.fromLTWH(104, 62, 112, 116), 8, Colors.white);
    _rrect(canvas, const Rect.fromLTWH(194, 62, 22, 116), 8, const Color(0xFFEAF2FE));
    _rrect(canvas, const Rect.fromLTWH(98, 52, 124, 16), 6, AfyaColors.primary);
    _rrect(canvas, const Rect.fromLTWH(98, 64, 124, 4), 2, AfyaColors.primaryDeep);

    // Sign with the cross.
    canvas.drawCircle(const Offset(160, 96), 19, _fill(AfyaColors.primary.withValues(alpha: 0.12)));
    canvas.drawCircle(const Offset(160, 96), 15, _fill(AfyaColors.primary));
    _cross(canvas, const Offset(160, 96), 16, Colors.white);

    // Windows and door.
    _windows(canvas, 114, 124, 2, 1, 14, 16, 6, _paleBlue);
    _windows(canvas, 184, 124, 2, 1, 14, 16, 6, _paleBlue);
    _rrect(canvas, const Rect.fromLTWH(143, 138, 34, 40), 5, AfyaColors.primary);
    _rrect(canvas, const Rect.fromLTWH(147, 143, 12, 35), 3, _paleBlue);
    _rrect(canvas, const Rect.fromLTWH(161, 143, 12, 35), 3, _paleBlue);

    // Greenery.
    _tree(canvas, 24, 182, 1.0);
    _tree(canvas, 298, 182, 0.9);
    for (final x in [84.0, 94.0, 226.0, 236.0]) {
      canvas.drawCircle(Offset(x, 180), 6, _fill(_leaf));
      canvas.drawCircle(Offset(x + 3, 178), 4, _fill(_leafLight));
    }

    // A small ambulance at the right-hand kerb.
    _rrect(canvas, const Rect.fromLTWH(228, 186, 44, 20), 5, Colors.white);
    _rrect(canvas, const Rect.fromLTWH(254, 190, 16, 11), 3, _paleBlue);
    _rrect(canvas, const Rect.fromLTWH(228, 198, 44, 3), 1.5, AfyaColors.primary);
    _cross(canvas, const Offset(240, 194), 8, AfyaColors.danger);
    canvas.drawCircle(const Offset(238, 207), 4.5, _fill(AfyaColors.ink));
    canvas.drawCircle(const Offset(262, 207), 4.5, _fill(AfyaColors.ink));
    canvas.drawCircle(const Offset(238, 207), 1.8, _fill(Colors.white));
    canvas.drawCircle(const Offset(262, 207), 1.8, _fill(Colors.white));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------------------------------------------
// Doctor (home banner). Design box 200 x 200. Transparent background so it sits on any blue.
// ---------------------------------------------------------------------------------------------------------------

class _DoctorPainter extends CustomPainter {
  const _DoctorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _scaleTo(canvas, size, 200, 200);

    // Floating plus signs.
    final plus = Colors.white.withValues(alpha: 0.35);
    _cross(canvas, const Offset(26, 46), 14, plus);
    _cross(canvas, const Offset(178, 74), 10, plus);
    _cross(canvas, const Offset(168, 22), 8, plus);

    // Coat (shoulders and body), cut off by the bottom edge.
    final body = Path()
      ..moveTo(28, 210)
      ..lineTo(28, 156)
      ..quadraticBezierTo(28, 120, 66, 112)
      ..lineTo(134, 112)
      ..quadraticBezierTo(172, 120, 172, 156)
      ..lineTo(172, 210)
      ..close();
    canvas.drawPath(body, _fill(Colors.white));
    // Sleeve shading.
    canvas.drawPath(
      Path()
        ..moveTo(28, 210)
        ..lineTo(28, 156)
        ..quadraticBezierTo(28, 124, 56, 115)
        ..lineTo(56, 210)
        ..close(),
      _fill(const Color(0xFFE3ECFB)),
    );
    // Shirt under the coat.
    canvas.drawPath(
      Path()
        ..moveTo(84, 112)
        ..lineTo(116, 112)
        ..lineTo(100, 150)
        ..close(),
      _fill(AfyaColors.primary),
    );
    // Lapels.
    canvas.drawPath(
      Path()
        ..moveTo(82, 112)
        ..lineTo(100, 156)
        ..lineTo(78, 140)
        ..close(),
      _fill(const Color(0xFFD6E4FE)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(118, 112)
        ..lineTo(100, 156)
        ..lineTo(122, 140)
        ..close(),
      _fill(const Color(0xFFD6E4FE)),
    );

    // Neck.
    _rrect(canvas, const Rect.fromLTWH(89, 92, 22, 26), 8, _skinShade);

    // Stethoscope.
    final tube = Paint()
      ..color = AfyaColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(78, 112)
        ..cubicTo(70, 146, 90, 168, 104, 164)
        ..cubicTo(122, 160, 126, 134, 122, 112),
      tube,
    );
    canvas.drawCircle(const Offset(104, 164), 6, _fill(const Color(0xFF9FB4E8)));
    canvas.drawCircle(const Offset(104, 164), 6, tube..strokeWidth = 2);
    canvas.drawCircle(const Offset(78, 110), 3, _fill(AfyaColors.ink));
    canvas.drawCircle(const Offset(122, 110), 3, _fill(AfyaColors.ink));

    // Head, ears and hair.
    canvas.drawCircle(const Offset(72, 74), 6, _fill(_skinShade));
    canvas.drawCircle(const Offset(128, 74), 6, _fill(_skinShade));
    canvas.drawCircle(const Offset(100, 70), 29, _fill(_skin));
    final hair = Path()
      ..moveTo(70, 66)
      ..quadraticBezierTo(70, 36, 100, 36)
      ..quadraticBezierTo(130, 36, 130, 66)
      ..quadraticBezierTo(116, 52, 100, 52)
      ..quadraticBezierTo(84, 52, 70, 66)
      ..close();
    canvas.drawPath(hair, _fill(_hair));
    canvas.drawCircle(const Offset(80, 44), 9, _fill(_hair));
    canvas.drawCircle(const Offset(100, 38), 10, _fill(_hair));
    canvas.drawCircle(const Offset(120, 44), 9, _fill(_hair));

    // Face.
    canvas.drawCircle(const Offset(90, 72), 2.8, _fill(_hair));
    canvas.drawCircle(const Offset(110, 72), 2.8, _fill(_hair));
    canvas.drawPath(
      Path()
        ..moveTo(91, 83)
        ..quadraticBezierTo(100, 91, 109, 83),
      Paint()
        ..color = const Color(0xFF5E3422)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(84, 80), 4, _fill(const Color(0xFFE08A6A).withValues(alpha: 0.35)));
    canvas.drawCircle(const Offset(116, 80), 4, _fill(const Color(0xFFE08A6A).withValues(alpha: 0.35)));

    // Name badge on the coat.
    _rrect(canvas, const Rect.fromLTWH(128, 140, 22, 14), 3, AfyaColors.tintStrong);
    _cross(canvas, const Offset(135, 147), 7, AfyaColors.primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------------------------------------------
// Find a provider (onboarding 1). Design box 250 x 200.
// ---------------------------------------------------------------------------------------------------------------

class _SearchPainter extends CustomPainter {
  const _SearchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _scaleTo(canvas, size, 250, 200);

    canvas.drawCircle(const Offset(125, 100), 92, _fill(AfyaColors.tint));
    // Result cards behind the magnifier.
    for (var i = 0; i < 3; i++) {
      final y = 36.0 + i * 46;
      final x = 34.0 + (i == 1 ? 14 : 0);
      _rrect(canvas, Rect.fromLTWH(x, y, 150, 38), 10, Colors.white);
      canvas.drawCircle(Offset(x + 20, y + 19), 11, _fill(_paleBlue));
      canvas.drawCircle(Offset(x + 20, y + 16), 4, _fill(AfyaColors.primary));
      _rrect(canvas, Rect.fromLTWH(x + 14, y + 22, 12, 6), 3, AfyaColors.primary);
      _rrect(canvas, Rect.fromLTWH(x + 40, y + 11, 70, 6), 3, AfyaColors.ink.withValues(alpha: 0.75));
      _rrect(canvas, Rect.fromLTWH(x + 40, y + 22, 48, 5), 2.5, _paleBlue);
      _rrect(
        canvas,
        Rect.fromLTWH(x + 118, y + 11, 24, 16),
        8,
        i == 1 ? AfyaColors.successTint : AfyaColors.tintStrong,
      );
    }

    // Map pin.
    final pin = Path()
      ..moveTo(196, 70)
      ..cubicTo(180, 70, 172, 82, 172, 94)
      ..cubicTo(172, 112, 196, 134, 196, 134)
      ..cubicTo(196, 134, 220, 112, 220, 94)
      ..cubicTo(220, 82, 212, 70, 196, 70)
      ..close();
    canvas.drawShadow(pin, AfyaColors.primary, 4, false);
    canvas.drawPath(pin, _fill(AfyaColors.primary));
    canvas.drawCircle(const Offset(196, 94), 10, _fill(Colors.white));
    _cross(canvas, const Offset(196, 94), 11, AfyaColors.primary);

    // Magnifier.
    final ring = Paint()
      ..color = AfyaColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(88, 120), 30, _fill(Colors.white.withValues(alpha: 0.55)));
    canvas.drawCircle(const Offset(88, 120), 30, ring);
    canvas.drawLine(const Offset(110, 142), const Offset(134, 166), ring..strokeWidth = 9);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------------------------------------------
// Calendar with a tick (onboarding 2). Design box 250 x 200.
// ---------------------------------------------------------------------------------------------------------------

class _CalendarPainter extends CustomPainter {
  const _CalendarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _scaleTo(canvas, size, 250, 200);

    canvas.drawCircle(const Offset(125, 100), 92, _fill(AfyaColors.tint));
    // Card with a soft shadow.
    final card = RRect.fromRectAndRadius(const Rect.fromLTWH(54, 38, 142, 128), const Radius.circular(16));
    canvas.drawShadow(Path()..addRRect(card), AfyaColors.primary, 8, false);
    canvas.drawRRect(card, _fill(Colors.white));
    // Header.
    canvas.save();
    canvas.clipRRect(card);
    canvas.drawRect(const Rect.fromLTWH(54, 38, 142, 36), _fill(AfyaColors.primary));
    canvas.restore();
    _rrect(canvas, const Rect.fromLTWH(84, 28, 8, 22), 4, AfyaColors.ink);
    _rrect(canvas, const Rect.fromLTWH(158, 28, 8, 22), 4, AfyaColors.ink);
    _rrect(canvas, const Rect.fromLTWH(74, 50, 50, 7), 3.5, Colors.white.withValues(alpha: 0.85));

    // Day grid.
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 5; c++) {
        final selected = r == 1 && c == 2;
        final cx = 72.0 + c * 26;
        final cy = 94.0 + r * 24;
        if (selected) {
          canvas.drawCircle(Offset(cx, cy), 11, _fill(AfyaColors.primary));
          canvas.drawCircle(Offset(cx, cy), 4, _fill(Colors.white));
        } else {
          _rrect(canvas, Rect.fromCenter(center: Offset(cx, cy), width: 12, height: 8), 4, _paleBlue);
        }
      }
    }

    // Success tick.
    canvas.drawCircle(const Offset(190, 150), 22, _fill(AfyaColors.success.withValues(alpha: 0.18)));
    canvas.drawCircle(const Offset(190, 150), 16, _fill(AfyaColors.success));
    canvas.drawPath(
      Path()
        ..moveTo(182, 150)
        ..lineTo(188, 156)
        ..lineTo(199, 143),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // A few sparkles.
    _cross(canvas, const Offset(40, 58), 9, _midBlue);
    _cross(canvas, const Offset(214, 56), 7, _midBlue);
    canvas.drawCircle(const Offset(36, 140), 4, _fill(_paleBlue));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------------------------------------------
// Shield with a lock and a cross (onboarding 3). Design box 200 x 200.
// ---------------------------------------------------------------------------------------------------------------

class _ShieldPainter extends CustomPainter {
  const _ShieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _scaleTo(canvas, size, 200, 200);

    canvas.drawCircle(const Offset(100, 100), 92, _fill(AfyaColors.tint));
    final shield = Path()
      ..moveTo(100, 26)
      ..lineTo(158, 46)
      ..lineTo(158, 98)
      ..cubicTo(158, 134, 130, 158, 100, 172)
      ..cubicTo(70, 158, 42, 134, 42, 98)
      ..lineTo(42, 46)
      ..close();
    canvas.drawShadow(shield, AfyaColors.primary, 8, false);
    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AfyaColors.primaryBright, AfyaColors.primaryDeep],
        ).createShader(const Rect.fromLTWH(42, 26, 116, 146)),
    );
    // Inner rim.
    canvas.drawPath(
      shield.transform(
        (Matrix4.identity()
              ..translateByDouble(100, 100, 0, 1)
              ..scaleByDouble(0.86, 0.86, 1, 1)
              ..translateByDouble(-100, -100, 0, 1))
            .storage,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Padlock.
    final shackle = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(86, 92)
        ..lineTo(86, 82)
        ..arcToPoint(const Offset(114, 82), radius: const Radius.circular(14), clockwise: true)
        ..lineTo(114, 92),
      shackle,
    );
    _rrect(canvas, const Rect.fromLTWH(76, 90, 48, 38), 9, Colors.white);
    _cross(canvas, const Offset(100, 109), 16, AfyaColors.primary);

    _cross(canvas, const Offset(36, 52), 9, const Color(0xFF8DB4F8));
    _cross(canvas, const Offset(168, 128), 8, const Color(0xFF8DB4F8));
    canvas.drawCircle(const Offset(164, 40), 4, _fill(_paleBlue));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
