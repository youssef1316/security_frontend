import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The shapes a week banner can be drawn with.
enum WeekPatternKind {
  squares,
  plaid,
  octagons,
  diamonds,
  circles,
  rings,
  triangles,
  stripes,
  dots,
}

/// One banner style: a base colour and a shape. Pure decoration: the week
/// number is always written as text next to it, so colour is never the only cue.
final class WeekPatternStyle {
  const WeekPatternStyle(this.base, this.kind);

  final Color base;
  final WeekPatternKind kind;

  /// The style of week [week] (1-based). Weeks past the list start again from
  /// the first style. Null (the "General" section) is a quiet grey.
  static WeekPatternStyle of(int? week) {
    if (week == null) {
      return const WeekPatternStyle(Color(0xFFB0B7BF), WeekPatternKind.dots);
    }
    return _styles[(week - 1) % _styles.length];
  }

  static const List<WeekPatternStyle> _styles = [
    WeekPatternStyle(Color(0xFFF2C46F), WeekPatternKind.squares),
    WeekPatternStyle(Color(0xFFB4BCC4), WeekPatternKind.plaid),
    WeekPatternStyle(Color(0xFF8FE3E6), WeekPatternKind.octagons),
    WeekPatternStyle(Color(0xFFADB5BB), WeekPatternKind.diamonds),
    WeekPatternStyle(Color(0xFF4DAF8E), WeekPatternKind.circles),
    WeekPatternStyle(Color(0xFF6A5ADF), WeekPatternKind.rings),
    WeekPatternStyle(Color(0xFF3B86DE), WeekPatternKind.triangles),
    WeekPatternStyle(Color(0xFF6C5CE0), WeekPatternKind.stripes),
    WeekPatternStyle(Color(0xFF9F98F2), WeekPatternKind.dots),
    WeekPatternStyle(Color(0xFF4FB592), WeekPatternKind.squares),
    WeekPatternStyle(Color(0xFFE8916B), WeekPatternKind.diamonds),
    WeekPatternStyle(Color(0xFFD978A8), WeekPatternKind.circles),
  ];
}

/// A decorative, generated pattern for a week card (no image files). Hidden
/// from screen readers.
class WeekPattern extends StatelessWidget {
  const WeekPattern({super.key, required this.week, this.height = 120});

  /// 1-based week number, or null for "General".
  final int? week;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: WeekPatternPainter(
            WeekPatternStyle.of(week),
            seed: week ?? 0,
          ),
        ),
      ),
    );
  }
}

/// Paints [style]: the base colour, then the shape repeated in lighter and
/// darker shades. [seed] keeps the "random" shading the same on every frame.
class WeekPatternPainter extends CustomPainter {
  WeekPatternPainter(this.style, {this.seed = 0});

  final WeekPatternStyle style;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = style.base);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final random = math.Random(seed * 7919 + style.kind.index);
    switch (style.kind) {
      case WeekPatternKind.squares:
        _squares(canvas, size, random);
      case WeekPatternKind.plaid:
        _plaid(canvas, size, random);
      case WeekPatternKind.octagons:
        _octagons(canvas, size, random);
      case WeekPatternKind.diamonds:
        _diamonds(canvas, size, random);
      case WeekPatternKind.circles:
        _circles(canvas, size, random);
      case WeekPatternKind.rings:
        _rings(canvas, size, random);
      case WeekPatternKind.triangles:
        _triangles(canvas, size, random);
      case WeekPatternKind.stripes:
        _stripes(canvas, size, random);
      case WeekPatternKind.dots:
        _dots(canvas, size, random);
    }
    canvas.restore();
  }

  /// A shade of the base colour: negative = darker, positive = lighter.
  Color _shade(double amount) {
    final hsl = HSLColor.fromColor(style.base);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  Paint _fill(math.Random r, {double spread = 0.08}) =>
      Paint()..color = _shade((r.nextDouble() * 2 - 1) * spread);

  Paint _stroke(math.Random r, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = _shade(-0.06 - r.nextDouble() * 0.06);

  void _squares(Canvas canvas, Size size, math.Random r) {
    const cell = 24.0;
    for (var y = 4.0; y < size.height; y += cell) {
      for (var x = 4.0; x < size.width; x += cell) {
        final pick = r.nextInt(4);
        if (pick == 0) continue;
        final rect = Rect.fromLTWH(x, y, cell - 6, cell - 6);
        canvas.drawRect(rect, _stroke(r, 2));
        if (pick == 3) canvas.drawRect(rect.deflate(5), _stroke(r, 2));
      }
    }
  }

  void _plaid(Canvas canvas, Size size, math.Random r) {
    for (var x = 0.0; x < size.width; x += 10 + r.nextDouble() * 30) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 2 + r.nextDouble() * 8, size.height),
        Paint()
          ..color = _shade(
            -0.05 - r.nextDouble() * 0.06,
          ).withValues(alpha: 0.6),
      );
    }
    for (var y = 0.0; y < size.height; y += 10 + r.nextDouble() * 30) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 2 + r.nextDouble() * 8),
        Paint()
          ..color = _shade(
            -0.05 - r.nextDouble() * 0.06,
          ).withValues(alpha: 0.6),
      );
    }
  }

  void _octagons(Canvas canvas, Size size, math.Random r) {
    const cell = 34.0;
    const radius = 17.0;
    for (var y = 0.0; y < size.height + cell; y += cell) {
      for (var x = 0.0; x < size.width + cell; x += cell) {
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final a = math.pi / 8 + i * math.pi / 4;
          final p = Offset(x + radius * math.cos(a), y + radius * math.sin(a));
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        canvas.drawPath(path, _fill(r, spread: 0.07));
      }
    }
  }

  void _diamonds(Canvas canvas, Size size, math.Random r) {
    const w = 36.0;
    const h = 24.0;
    for (var row = 0; row * h / 2 < size.height + h; row++) {
      final offset = row.isOdd ? w / 2 : 0.0;
      for (var x = -w + offset; x < size.width + w; x += w) {
        final cy = row * h / 2;
        final path = Path()
          ..moveTo(x + w / 2, cy - h / 2)
          ..lineTo(x + w, cy)
          ..lineTo(x + w / 2, cy + h / 2)
          ..lineTo(x, cy)
          ..close();
        canvas.drawPath(path, _fill(r, spread: 0.1));
      }
    }
  }

  void _circles(Canvas canvas, Size size, math.Random r) {
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset(r.nextDouble() * size.width, r.nextDouble() * size.height),
        18 + r.nextDouble() * 26,
        Paint()
          ..color = _shade(
            -0.08 + r.nextDouble() * 0.12,
          ).withValues(alpha: 0.45),
      );
    }
  }

  void _rings(Canvas canvas, Size size, math.Random r) {
    const cell = 24.0;
    for (var y = cell / 2; y < size.height + cell; y += cell) {
      for (var x = cell / 2; x < size.width + cell; x += cell) {
        final pick = r.nextInt(3);
        final center = Offset(x, y);
        if (pick == 0) {
          canvas.drawCircle(center, 4, _fill(r, spread: 0.1));
        } else {
          canvas.drawCircle(center, pick == 1 ? 7 : 10, _stroke(r, 3));
        }
      }
    }
  }

  void _triangles(Canvas canvas, Size size, math.Random r) {
    const cell = 30.0;
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final upper = Path()
          ..moveTo(x, y)
          ..lineTo(x + cell, y)
          ..lineTo(x, y + cell)
          ..close();
        final lower = Path()
          ..moveTo(x + cell, y)
          ..lineTo(x + cell, y + cell)
          ..lineTo(x, y + cell)
          ..close();
        canvas.drawPath(upper, _fill(r, spread: 0.06));
        canvas.drawPath(lower, _fill(r, spread: 0.06));
      }
    }
  }

  void _stripes(Canvas canvas, Size size, math.Random r) {
    const band = 22.0;
    for (var x = -size.height; x < size.width + size.height; x += band) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + size.height * 0.6, 0)
        ..lineTo(x + size.height * 0.6 + band, 0)
        ..lineTo(x + band, size.height)
        ..close();
      canvas.drawPath(path, _fill(r, spread: 0.06));
    }
  }

  void _dots(Canvas canvas, Size size, math.Random r) {
    const cell = 22.0;
    for (var y = cell / 2; y < size.height + cell; y += cell) {
      for (var x = cell / 2; x < size.width + cell; x += cell) {
        final pick = r.nextInt(4);
        final center = Offset(x, y);
        if (pick == 0) {
          canvas.drawCircle(center, 8, _stroke(r, 2.5));
        } else {
          canvas.drawCircle(
            center,
            3 + r.nextDouble() * 3,
            _fill(r, spread: 0.08),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(WeekPatternPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.seed != seed;
}
