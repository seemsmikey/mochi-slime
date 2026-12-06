import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/palette.dart';

/// Mochi's room: a soft pastel box of sunlight, plants and tiny clutter.
class RoomBackground extends StatefulWidget {
  final bool animate;

  const RoomBackground({super.key, this.animate = true});

  @override
  State<RoomBackground> createState() => _RoomBackgroundState();
}

class _RoomBackgroundState extends State<RoomBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant RoomBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _RoomPainter(t: _controller.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _RoomPainter extends CustomPainter {
  final double t;

  _RoomPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint();

    // Wall.
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: Palette.roomSky,
    ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), paint);

    // Blurred sun patches on the wall.
    paint
      ..shader = null
      ..color = Colors.white.withValues(alpha: .22);
    canvas.drawCircle(Offset(w * .18, h * .18), w * .22, paint);
    paint.color = Palette.peach.withValues(alpha: .12);
    canvas.drawCircle(Offset(w * .88, h * .34), w * .2, paint);

    _paintWindow(canvas, w, h);
    _paintShelf(canvas, w, h);
    _paintLights(canvas, w, h);
    _paintFloor(canvas, w, h);
    _paintRug(canvas, w, h);
    _paintPlant(canvas, w, h);
    _paintFrame(canvas, w, h);
    _paintMotes(canvas, w, h);
  }

  void _paintWindow(Canvas canvas, double w, double h) {
    final rect = Rect.fromLTWH(w * .58, h * .085, w * .31, h * .185);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(w * .035));
    final paint = Paint()..color = Colors.white.withValues(alpha: .7);
    canvas.drawRRect(rr.inflate(5), paint);

    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFBFE6F7), Color(0xFFFFE2BE)],
    ).createShader(rect);
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(rect, paint);
    paint.shader = null;

    // Little sun.
    paint.color = const Color(0xFFFFF0B8);
    canvas.drawCircle(
      Offset(rect.left + rect.width * .74, rect.top + rect.height * .34),
      rect.width * .13,
      paint,
    );
    paint.color = Colors.white.withValues(alpha: .75);
    canvas.drawCircle(
      Offset(rect.left + rect.width * .28, rect.top + rect.height * .38),
      rect.width * .085,
      paint,
    );
    canvas.drawCircle(
      Offset(rect.left + rect.width * .36, rect.top + rect.height * .42),
      rect.width * .11,
      paint,
    );
    canvas.drawCircle(
      Offset(rect.left + rect.width * .52, rect.top + rect.height * .68),
      rect.width * .1,
      paint,
    );

    // Window cross.
    final bar = Paint()
      ..color = Colors.white.withValues(alpha: .82)
      ..strokeWidth = 4;
    canvas.drawLine(
      Offset(rect.center.dx, rect.top),
      Offset(rect.center.dx, rect.bottom),
      bar,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top + rect.height * .52),
      Offset(rect.right, rect.top + rect.height * .52),
      bar,
    );
    canvas.restore();

    // Sill.
    paint.color = Colors.white.withValues(alpha: .85);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left - 8, rect.bottom - 2, rect.width + 16, 9),
        const Radius.circular(6),
      ),
      paint,
    );
    // Tiny cactus on the sill.
    paint.color = Palette.mintDeep.withValues(alpha: .85);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left + 14, rect.bottom - 24, 10, 22),
        const Radius.circular(6),
      ),
      paint,
    );
    canvas.drawCircle(Offset(rect.left + 19, rect.bottom - 24), 5, paint);
    paint.color = Palette.peach.withValues(alpha: .9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left + 9, rect.bottom - 8, 20, 8),
        const Radius.circular(3),
      ),
      paint,
    );
  }

  void _paintShelf(Canvas canvas, double w, double h) {
    final paint = Paint()
      ..color = const Color(0xFFE9BFA9).withValues(alpha: .7);
    final shelf = Rect.fromLTWH(w * .045, h * .30, w * .22, 7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shelf, const Radius.circular(4)),
      paint,
    );

    // Jars and a book.
    final jar = Paint()..color = Palette.lavender.withValues(alpha: .5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .075, h * .255, w * .05, h * .045),
        const Radius.circular(5),
      ),
      jar,
    );
    paint.color = Palette.butter.withValues(alpha: .75);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .142, h * .26, w * .045, h * .04),
        const Radius.circular(5),
      ),
      paint,
    );
    paint.color = Palette.blush.withValues(alpha: .7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .198, h * .264, w * .035, h * .036),
        const Radius.circular(4),
      ),
      paint,
    );

    // Little frames below.
    paint.color = Colors.white.withValues(alpha: .65);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .055, h * .39, w * .075, h * .055),
        const Radius.circular(4),
      ),
      paint,
    );
    paint.color = Palette.sky.withValues(alpha: .5);
    canvas.drawRect(
      Rect.fromLTWH(w * .065, h * .40, w * .055, h * .035),
      paint,
    );
  }

  void _paintLights(Canvas canvas, double w, double h) {
    final wire = Paint()
      ..color = Palette.ink.withValues(alpha: .16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..moveTo(0, h * .045)
      ..quadraticBezierTo(w * .28, h * .10, w * .56, h * .052)
      ..quadraticBezierTo(w * .82, h * .01, w, h * .06);
    canvas.drawPath(path, wire);

    for (var i = 0; i < 7; i++) {
      final x = w * (.06 + i * .145);
      final y = h * (.06 + math.sin(i * 1.4) * .018);
      final glow = 0.72 + math.sin(t * math.pi * 2 + i) * .08;
      canvas.drawCircle(
        Offset(x, y + 8),
        3.2,
        Paint()..color = Palette.butter.withValues(alpha: glow),
      );
      canvas.drawCircle(
        Offset(x, y + 8),
        7,
        Paint()..color = Palette.butter.withValues(alpha: .12),
      );
    }
  }

  void _paintFloor(Canvas canvas, double w, double h) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFF1C8B4).withValues(alpha: .36),
          const Color(0xFFE9B8A8).withValues(alpha: .62),
        ],
      ).createShader(Rect.fromLTWH(0, h * .74, w, h * .26));
    canvas.drawRect(Rect.fromLTWH(0, h * .74, w, h * .26), paint);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: .18)
      ..strokeWidth = 2;
    for (var i = 0; i < 5; i++) {
      final y = h * (.78 + i * .045);
      canvas.drawLine(Offset(0, y), Offset(w, y), line);
    }
  }

  void _paintRug(Canvas canvas, double w, double h) {
    final center = Offset(w * .5, h * .86);
    final rect = Rect.fromCenter(
      center: center,
      width: w * .74,
      height: h * .2,
    );
    final paint = Paint()..color = Palette.blush.withValues(alpha: .26);
    canvas.drawOval(rect, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: .3);
    canvas.drawOval(rect.deflate(12), paint);
    canvas.drawOval(rect.deflate(26), paint);
  }

  void _paintPlant(Canvas canvas, double w, double h) {
    final x = w * .9;
    final y = h * .69;
    final paint = Paint()
      ..color = const Color(0xFFE9A98B).withValues(alpha: .85);
    final pot = Path()
      ..moveTo(x - w * .055, y)
      ..lineTo(x + w * .055, y)
      ..lineTo(x + w * .037, y + h * .055)
      ..lineTo(x - w * .037, y + h * .055)
      ..close();
    canvas.drawPath(pot, paint);

    final leaf = Paint()..color = Palette.mintDeep.withValues(alpha: .58);
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + (i - 2) * .42;
      final dx = math.cos(angle) * w * .075;
      final dy = math.sin(angle) * h * .075;
      canvas.save();
      canvas.translate(x + dx, y + dy);
      canvas.rotate(angle + math.pi / 2);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * .035, height: h * .085),
        leaf,
      );
      canvas.restore();
    }
  }

  void _paintFrame(Canvas canvas, double w, double h) {
    final rect = Rect.fromLTWH(w * .045, h * .47, w * .13, h * .11);
    final paint = Paint()..color = Colors.white.withValues(alpha: .6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      paint,
    );
    paint.color = Palette.mint.withValues(alpha: .25);
    canvas.drawRect(rect.deflate(6), paint);
    paint.color = Palette.butter.withValues(alpha: .55);
    canvas.drawCircle(
      Offset(rect.left + rect.width * .35, rect.top + rect.height * .4),
      6,
      paint,
    );
    paint.color = Palette.mintDeep.withValues(alpha: .3);
    canvas.drawOval(
      Rect.fromLTWH(
        rect.left + 10,
        rect.top + rect.height * .55,
        rect.width * .6,
        10,
      ),
      paint,
    );
  }

  void _paintMotes(Canvas canvas, double w, double h) {
    final paint = Paint();
    for (var i = 0; i < 12; i++) {
      final seed = i * 12.9898;
      final speed = .25 + (i % 4) * .08;
      final dx = (w * ((seed * 7.13) % 1) + t * w * .04 * speed) % w;
      final dy =
          h * (.15 + ((seed * 3.71) % .65)) +
          math.sin(t * math.pi * 2 + i) * 14;
      final alpha = .10 + .08 * (0.5 + 0.5 * math.sin(t * math.pi * 2 + i * 2));
      paint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(dx, dy), i.isEven ? 2.2 : 1.4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RoomPainter oldDelegate) => oldDelegate.t != t;
}
