import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/palette.dart';

/// Mochi's body, face and all of the ways you can bother them.
class SlimeStage extends StatefulWidget {
  final AppState app;
  final bool compact;

  const SlimeStage({super.key, required this.app, this.compact = false});

  @override
  State<SlimeStage> createState() => SlimeStageState();
}

class SlimeStageState extends State<SlimeStage> with TickerProviderStateMixin {
  late final AnimationController _breathe;
  late final AnimationController _squish;
  final math.Random _random = math.Random();
  final List<_Particle> _particles = [];
  Timer? _particleTimer;
  Timer? _blinkTimer;
  StreamSubscription<AccelerometerEvent>? _shakeSub;
  DateTime _lastParticleTick = DateTime.now();
  DateTime _lastShake = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastRub = DateTime.fromMillisecondsSinceEpoch(0);
  double _blink = 0;
  Offset _drag = Offset.zero;
  bool _dragging = false;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _breathe = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
    _squish = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 640),
    );
    _scheduleBlink();
    _listenForShake();
  }

  void _listenForShake() {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      _shakeSub =
          accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
              .listen(
                (event) {
                  final force = math.sqrt(
                    event.x * event.x + event.y * event.y + event.z * event.z,
                  );
                  final now = DateTime.now();
                  if (force > 22 && now.difference(_lastShake).inSeconds > 3) {
                    _lastShake = now;
                    final reaction = widget.app.react('shake');
                    _squish.forward(from: 0);
                    _spawn(reaction.particles);
                  }
                },
                onError: (_) {},
                cancelOnError: true,
              );
    } catch (_) {
      // A device without motion sensors is still a perfectly good slime room.
    }
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 2300 + _random.nextInt(3600)),
      () async {
        if (!mounted) return;
        setState(() => _blink = 1);
        await Future<void>.delayed(const Duration(milliseconds: 115));
        if (!mounted) return;
        setState(() => _blink = 0);
        _scheduleBlink();
      },
    );
  }

  @override
  void dispose() {
    _particleTimer?.cancel();
    _blinkTimer?.cancel();
    _shakeSub?.cancel();
    _breathe.dispose();
    _squish.dispose();
    super.dispose();
  }

  /// Called by the home screen when an action outside the slime happens.
  void playReaction(SlimeReaction reaction) {
    if (!mounted) return;
    _squish.forward(from: 0);
    _spawn(reaction.particles);
  }

  void _act(String kind) {
    final reaction = widget.app.react(kind);
    _squish.forward(from: 0);
    _spawn(reaction.particles);
  }

  void _spawn(List<String> emojis) {
    if (emojis.isEmpty || !mounted) return;
    for (final emoji in emojis.take(6)) {
      _particles.add(
        _Particle(
          emoji: emoji,
          x: .5 + (_random.nextDouble() - .5) * .28,
          y: .5 + (_random.nextDouble() - .5) * .2,
          vx: (_random.nextDouble() - .5) * .26,
          vy: -.16 - _random.nextDouble() * .2,
          size: 18 + _random.nextDouble() * 14,
          life: 1.9 + _random.nextDouble() * .9,
          maxLife: 2.8,
          spin: (_random.nextDouble() - .5) * 2,
        ),
      );
    }
    _lastParticleTick = DateTime.now();
    _particleTimer ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _tickParticles(),
    );
    setState(() {});
  }

  void _tickParticles() {
    final now = DateTime.now();
    final dt = now.difference(_lastParticleTick).inMicroseconds / 1e6;
    _lastParticleTick = now;
    if (_particles.isEmpty) {
      _particleTimer?.cancel();
      _particleTimer = null;
      return;
    }
    for (final p in _particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += .24 * dt;
      p.angle += p.spin * dt;
    }
    _particles.removeWhere((p) => p.life <= 0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.app, _breathe, _squish]),
      builder: (context, _) {
        final skin = widget.app.skin;
        final mood = widget.app.mood;
        final speech = widget.app.speech;
        final double expressionSquish = switch (mood) {
          Mood.excited => .16,
          Mood.happy => .08,
          Mood.loved => .07,
          Mood.angry => .14,
          Mood.annoyed => .07,
          Mood.scared => .1,
          Mood.sad => .06,
          Mood.sick => .09,
          Mood.hungry => .08,
          Mood.dizzy => .12,
          Mood.sleepy => .05,
          Mood.curious => .05,
          Mood.eating => .05,
          Mood.content => 0,
        };
        final squish = _squish.isAnimating
            ? math.sin(_squish.value * math.pi)
            : expressionSquish;
        final breathe = math.sin(_breathe.value * math.pi * 2);
        final stretch = mood == Mood.excited ? .12 : 0;

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final bubbleHeight = widget.compact ? 78.0 : 96.0;
            final slimeHeight = math.max(140.0, height - bubbleHeight);

            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: bubbleHeight,
                  child: _SpeechArea(
                    speech: speech,
                    app: widget.app,
                    compact: widget.compact,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: slimeHeight,
                  child: Center(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _act('poke'),
                        onDoubleTap: () => _act('doubleTap'),
                        onLongPressStart: (_) {
                          _holding = true;
                          setState(() {});
                          _act('hold');
                        },
                        onLongPressMoveUpdate: (_) {
                          final now = DateTime.now();
                          if (now.difference(_lastRub).inMilliseconds > 1050) {
                            _lastRub = now;
                            _act('rub');
                          }
                        },
                        onLongPressEnd: (_) {
                          _holding = false;
                          if (mounted) setState(() {});
                        },
                        onPanStart: (_) => setState(() => _dragging = true),
                        onPanUpdate: (details) {
                          setState(() {
                            _drag += details.delta;
                            final maxX = width * .16;
                            final maxY = slimeHeight * .12;
                            _drag = Offset(
                              _drag.dx.clamp(-maxX, maxX),
                              _drag.dy.clamp(-maxY, maxY),
                            );
                          });
                        },
                        onPanEnd: (_) {
                          final moved = _drag.distance;
                          setState(() {
                            _dragging = false;
                            _drag = Offset.zero;
                          });
                          if (moved > 18) _act('drag');
                        },
                        child: AnimatedContainer(
                          duration: _dragging
                              ? Duration.zero
                              : const Duration(milliseconds: 380),
                          curve: Curves.elasticOut,
                          transform: Matrix4.translationValues(
                            _drag.dx,
                            _drag.dy,
                            0,
                          ),
                          child: Transform.scale(
                            scaleX: 1 + (squish - stretch) * .16,
                            scaleY: 1 + (squish + stretch) * .16,
                            alignment: Alignment.bottomCenter,
                            child: SizedBox(
                              width: math.min(width * .9, 390),
                              height: slimeHeight,
                              child: CustomPaint(
                                painter: SlimePainter(
                                  skin: skin,
                                  mood: mood,
                                  t: _breathe.value,
                                  squash: squish,
                                  blink: _blink,
                                  breathe: breathe,
                                  holding: _holding,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final p in _particles)
                  Positioned(
                    left: p.x * width - 18,
                    top: bubbleHeight + p.y * slimeHeight - 18,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: (p.life / p.maxLife).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: p.angle,
                          child: Text(
                            p.emoji,
                            style: TextStyle(fontSize: p.size, height: 1),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SpeechArea extends StatelessWidget {
  final String? speech;
  final AppState app;
  final bool compact;

  const _SpeechArea({
    required this.speech,
    required this.app,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: Tween<double>(begin: .82, end: 1).animate(animation),
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: Offset(0, .14),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: speech == null
          ? Align(
              key: const ValueKey('quiet'),
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  app.sleeping ? 'zzz…' : 'psst. I am extremely squishy.',
                  style: AppTheme.body(
                    compact ? 11.5 : 12.5,
                    color: Palette.inkFaint,
                  ),
                ),
              ),
            )
          : Align(
              key: ValueKey(speech),
              alignment: Alignment.bottomCenter,
              child: MochiSpeechBubble(
                text: speech!,
                mood: app.moodLabel,
                compact: compact,
              ),
            ),
    );
  }
}

class MochiSpeechBubble extends StatelessWidget {
  final String text;
  final String mood;
  final bool compact;

  const MochiSpeechBubble({
    super.key,
    required this.text,
    required this.mood,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? 360 : 430),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, 11, 16, 12),
            decoration: BoxDecoration(
              color: Palette.paper.withValues(alpha: .97),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Palette.ink.withValues(alpha: .09),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.left,
                  style: AppTheme.body(
                    compact ? 13 : 14.5,
                    height: 1.32,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -2),
            child: CustomPaint(
              size: const Size(22, 10),
              painter: _BubbleTailPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(
        size.width * .35,
        size.height * .9,
        size.width * .5,
        size.height,
      )
      ..quadraticBezierTo(size.width * .65, size.height * .9, size.width, 0)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = Palette.paper.withValues(alpha: .97),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Particle {
  final String emoji;
  double x;
  double y;
  final double vx;
  double vy;
  final double size;
  final double spin;
  double angle = 0;
  double life;
  final double maxLife;

  _Particle({
    required this.emoji,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.life,
    required this.maxLife,
    required this.spin,
  });
}

/// A small avatar version of Mochi, for chat bubbles and lists.
class MiniMochi extends StatelessWidget {
  final SlimeSkin skin;
  final Mood mood;
  final double size;

  const MiniMochi({
    super.key,
    required this.skin,
    this.mood = Mood.content,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: SlimePainter(
          skin: skin,
          mood: mood,
          t: .2,
          squash: 0,
          blink: 0,
          breathe: 0,
        ),
      ),
    );
  }
}

class SlimePainter extends CustomPainter {
  final SlimeSkin skin;
  final Mood mood;
  final double t;
  final double squash;
  final double blink;
  final double breathe;
  final bool holding;

  SlimePainter({
    required this.skin,
    required this.mood,
    required this.t,
    this.squash = 0,
    this.blink = 0,
    this.breathe = 0,
    this.holding = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h * .58;
    final rx = math.min(w * .35, h * .34);
    final ry = math.min(w * .33, h * .32);

    _paintShadow(canvas, cx, cy + ry * .98, rx * .9, ry * .2);
    _paintGlow(canvas, cx, cy, rx * 1.35);
    final body = _bodyPath(cx, cy, rx, ry);

    // A soft rim underneath gives the goo some depth.
    canvas.save();
    canvas.translate(0, ry * .045);
    canvas.drawPath(
      _bodyPath(cx, cy, rx * 1.005, ry * 1.005),
      Paint()..color = skin.deep.withValues(alpha: .35),
    );
    canvas.restore();

    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.35, -.45),
        radius: 1.05,
        colors: [skin.light, skin.mid, skin.deep],
        stops: const [0, .58, 1],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: rx * 1.3));
    canvas.drawPath(body, bodyPaint);
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, rx * .012)
        ..color = skin.deep.withValues(alpha: .24),
    );

    canvas.save();
    canvas.clipPath(body);
    _paintHighlights(canvas, cx, cy, rx, ry);
    _paintFace(canvas, cx, cy, rx, ry);
    canvas.restore();

    _paintSprout(canvas, cx, cy, rx, ry);

    if (mood == Mood.angry) _paintSteam(canvas, cx, cy, rx, ry);
    if (mood == Mood.loved) _paintHearts(canvas, cx, cy, rx, ry);
    if (mood == Mood.sleepy) _paintSleep(canvas, cx, cy, rx, ry);
    if (mood == Mood.sad) _paintTear(canvas, cx, cy, rx, ry);
    if (mood == Mood.sick) _paintSweat(canvas, cx, cy, rx, ry);
    if (mood == Mood.hungry) _paintDrool(canvas, cx, cy, rx, ry);
    if (mood == Mood.curious) _paintQuestion(canvas, cx, cy, rx, ry);
  }

  Path _bodyPath(double cx, double cy, double rx, double ry) {
    final path = Path();
    const steps = 100;
    final pts = <Offset>[];
    for (var i = 0; i < steps; i++) {
      final a = math.pi * 2 * i / steps;
      final wobble =
          1 +
          .028 * math.sin(3 * a + t * math.pi * 2 * .8) +
          .016 * math.sin(5 * a - t * math.pi * 2 * .6);
      var x = cx + math.cos(a) * rx * wobble * (1 + breathe * .012);
      var y = cy + math.sin(a) * ry * wobble * (1 + breathe * .018);
      // A little weighted puddle at the bottom.
      if (math.sin(a) > .72) {
        y += (math.sin(a) - .72) * ry * .1;
      }
      // Tiny nub arms.
      if (math.sin(a) > .15 && math.sin(a) < .55) {
        x += math.cos(a).sign * rx * .035;
      }
      pts.add(Offset(x, y));
    }
    path.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length; i++) {
      final current = pts[i];
      final next = pts[(i + 1) % pts.length];
      final mid = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  void _paintShadow(Canvas canvas, double cx, double cy, double rx, double ry) {
    final rect = Rect.fromCenter(
      center: Offset(cx, cy + ry),
      width: rx * 1.9,
      height: ry * 2.1,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = Palette.ink.withValues(alpha: .1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
  }

  void _paintGlow(Canvas canvas, double cx, double cy, double radius) {
    final glowPulse = 1 + .14 * math.sin(t * math.pi * 2);
    final shader =
        RadialGradient(
          colors: [
            skin.light.withValues(alpha: .38 * glowPulse),
            skin.light.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(cx, cy), radius: radius * glowPulse),
        );
    canvas.drawCircle(
      Offset(cx, cy),
      radius * glowPulse,
      Paint()..shader = shader,
    );
  }

  void _paintHighlights(
    Canvas canvas,
    double cx,
    double cy,
    double rx,
    double ry,
  ) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .38);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - rx * .36, cy - ry * .46),
        width: rx * .42,
        height: ry * .24,
      ),
      paint,
    );
    paint.color = Colors.white.withValues(alpha: .22);
    canvas.drawCircle(Offset(cx + rx * .46, cy - ry * .38), rx * .055, paint);
    canvas.drawCircle(Offset(cx - rx * .12, cy + ry * .52), rx * .04, paint);
    // Bottom inner glow, like light passing through jelly.
    paint.color = skin.light.withValues(alpha: .2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + ry * .52),
        width: rx * 1.1,
        height: ry * .35,
      ),
      paint,
    );
  }

  void _paintFace(Canvas canvas, double cx, double cy, double rx, double ry) {
    final eyeY = cy - ry * .1;
    final eyeGap = rx * .37;
    final eyeSize = rx * .14;
    final ink = Paint()..color = const Color(0xFF3D3338);
    final white = Paint()..color = Colors.white;
    final blush = Paint()..color = skin.blush.withValues(alpha: .42);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - rx * .58, eyeY + ry * .3),
        width: rx * .34,
        height: ry * .15,
      ),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + rx * .58, eyeY + ry * .3),
        width: rx * .34,
        height: ry * .15,
      ),
      blush,
    );

    final closedHappy =
        mood == Mood.happy || mood == Mood.excited || mood == Mood.eating;
    final sleepy = mood == Mood.sleepy;
    final scared = mood == Mood.scared;
    final dizzy = mood == Mood.dizzy;
    final sick = mood == Mood.sick;
    final annoyed = mood == Mood.annoyed || mood == Mood.angry;
    final sad = mood == Mood.sad;

    if (dizzy) {
      for (final sx in [-1.0, 1.0]) {
        _spiral(canvas, Offset(cx + eyeGap * sx, eyeY), eyeSize * .95, ink);
      }
    } else if (sick) {
      for (final sx in [-1.0, 1.0]) {
        final c = Offset(cx + eyeGap * sx, eyeY);
        canvas.drawLine(
          c + Offset(-eyeSize * .6, -eyeSize * .6),
          c + Offset(eyeSize * .6, eyeSize * .6),
          Paint()
            ..color = const Color(0xFF3D3338)
            ..strokeWidth = eyeSize * .22
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          c + Offset(eyeSize * .6, -eyeSize * .6),
          c + Offset(-eyeSize * .6, eyeSize * .6),
          Paint()
            ..color = const Color(0xFF3D3338)
            ..strokeWidth = eyeSize * .22
            ..strokeCap = StrokeCap.round,
        );
      }
    } else if (scared) {
      for (final sx in [-1.0, 1.0]) {
        final c = Offset(cx + eyeGap * sx, eyeY);
        canvas.drawOval(
          Rect.fromCenter(
            center: c,
            width: eyeSize * 2.1,
            height: eyeSize * 2.35,
          ),
          white,
        );
        canvas.drawCircle(
          c + Offset(eyeSize * .1, eyeSize * .15),
          eyeSize * .52,
          ink,
        );
        canvas.drawCircle(
          c + Offset(eyeSize * .0, eyeSize * .0),
          eyeSize * .18,
          Paint()..color = Colors.white.withValues(alpha: .85),
        );
      }
    } else if (sleepy ||
        (closedHappy && mood != Mood.excited) ||
        (mood == Mood.content && blink > .5) ||
        (mood == Mood.curious && blink > .65)) {
      for (final sx in [-1.0, 1.0]) {
        final c = Offset(cx + eyeGap * sx, eyeY);
        final path = Path()
          ..moveTo(c.dx - eyeSize, c.dy + eyeSize * .15)
          ..quadraticBezierTo(
            c.dx,
            c.dy - eyeSize * .9,
            c.dx + eyeSize,
            c.dy + eyeSize * .15,
          );
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF3D3338)
            ..style = PaintingStyle.stroke
            ..strokeWidth = eyeSize * .3
            ..strokeCap = StrokeCap.round,
        );
      }
    } else if (mood == Mood.loved) {
      _heartEye(
        canvas,
        Offset(cx - eyeGap, eyeY),
        eyeSize,
        Paint()..color = const Color(0xFFE2697C),
      );
      _heartEye(
        canvas,
        Offset(cx + eyeGap, eyeY),
        eyeSize,
        Paint()..color = const Color(0xFFE2697C),
      );
    } else {
      final eyeH =
          (mood == Mood.excited
              ? 2.25
              : annoyed && mood == Mood.annoyed
              ? 1.2
              : 2.1) *
          eyeSize *
          (1 - blink * .9);
      final eyeW = (mood == Mood.excited ? 2.0 : 1.8) * eyeSize;
      for (final sx in [-1.0, 1.0]) {
        final c = Offset(cx + eyeGap * sx, eyeY);
        canvas.drawOval(
          Rect.fromCenter(center: c, width: eyeW, height: eyeH),
          ink,
        );
        if (mood != Mood.annoyed && mood != Mood.angry && blink < .4) {
          canvas.drawCircle(
            c + Offset(-eyeSize * .35, -eyeSize * .45),
            eyeSize * .42,
            Paint()..color = Colors.white.withValues(alpha: .9),
          );
          canvas.drawCircle(
            c + Offset(eyeSize * .35, eyeSize * .4),
            eyeSize * .16,
            Paint()..color = Colors.white.withValues(alpha: .5),
          );
        }
      }
      if (mood == Mood.angry || mood == Mood.annoyed) {
        final brow = Paint()
          ..color = const Color(0xFF3D3338).withValues(alpha: .8)
          ..strokeWidth = eyeSize * .25
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx - eyeGap - eyeSize, eyeY - eyeSize * 1.45),
          Offset(cx - eyeGap + eyeSize * .8, eyeY - eyeSize * 1.05),
          brow,
        );
        canvas.drawLine(
          Offset(cx + eyeGap + eyeSize, eyeY - eyeSize * 1.45),
          Offset(cx + eyeGap - eyeSize * .8, eyeY - eyeSize * 1.05),
          brow,
        );
      }
      if (sad) {
        final brow = Paint()
          ..color = const Color(0xFF3D3338).withValues(alpha: .55)
          ..strokeWidth = eyeSize * .2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx - eyeGap - eyeSize * .8, eyeY - eyeSize * 1.5),
          Offset(cx - eyeGap + eyeSize * .4, eyeY - eyeSize * 1.7),
          brow,
        );
        canvas.drawLine(
          Offset(cx + eyeGap + eyeSize * .8, eyeY - eyeSize * 1.5),
          Offset(cx + eyeGap - eyeSize * .4, eyeY - eyeSize * 1.7),
          brow,
        );
      }
    }

    if (mood == Mood.curious) {
      final brow = Paint()
        ..color = const Color(0xFF3D3338).withValues(alpha: .6)
        ..strokeWidth = eyeSize * .2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(cx + eyeGap - eyeSize, eyeY - eyeSize * 1.7),
        Offset(cx + eyeGap + eyeSize, eyeY - eyeSize * 2.0),
        brow,
      );
    }

    _paintMouth(canvas, cx, cy, rx, ry);
  }

  void _paintMouth(Canvas canvas, double cx, double cy, double rx, double ry) {
    final mouthY = cy + ry * .32;
    final ink = Paint()
      ..color = const Color(0xFF4B343C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, rx * .026)
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = const Color(0xFF5C3B45);

    Path smile() => Path()
      ..moveTo(cx - rx * .13, mouthY)
      ..quadraticBezierTo(cx, mouthY + ry * .11, cx + rx * .13, mouthY);

    Path frown() => Path()
      ..moveTo(cx - rx * .11, mouthY + ry * .04)
      ..quadraticBezierTo(
        cx,
        mouthY - ry * .06,
        cx + rx * .11,
        mouthY + ry * .04,
      );

    switch (mood) {
      case Mood.excited:
      case Mood.happy:
      case Mood.loved:
        canvas.drawPath(
          Path()
            ..moveTo(cx - rx * .15, mouthY)
            ..quadraticBezierTo(cx, mouthY + ry * .22, cx + rx * .15, mouthY)
            ..close(),
          fill,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + ry * .12),
            width: rx * .1,
            height: ry * .05,
          ),
          Paint()..color = skin.blush.withValues(alpha: .85),
        );
        break;
      case Mood.annoyed:
      case Mood.angry:
        canvas.drawPath(
          Path()
            ..moveTo(cx - rx * .12, mouthY)
            ..quadraticBezierTo(cx - rx * .04, mouthY - ry * .03, cx, mouthY)
            ..quadraticBezierTo(
              cx + rx * .04,
              mouthY + ry * .03,
              cx + rx * .12,
              mouthY,
            ),
          ink,
        );
        break;
      case Mood.sad:
        canvas.drawPath(frown(), ink);
        break;
      case Mood.scared:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + ry * .02),
            width: rx * .11,
            height: ry * .1,
          ),
          fill,
        );
        break;
      case Mood.sleepy:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + ry * .02),
            width: rx * .07,
            height: ry * .06,
          ),
          fill,
        );
        break;
      case Mood.hungry:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + ry * .04),
            width: rx * .17,
            height: ry * .14,
          ),
          fill,
        );
        break;
      case Mood.dizzy:
      case Mood.sick:
        canvas.drawPath(
          Path()
            ..moveTo(cx - rx * .12, mouthY)
            ..quadraticBezierTo(cx - rx * .04, mouthY - ry * .045, cx, mouthY)
            ..quadraticBezierTo(
              cx + rx * .04,
              mouthY + ry * .045,
              cx + rx * .12,
              mouthY,
            ),
          ink,
        );
        break;
      case Mood.eating:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + ry * .02),
            width: rx * .1,
            height: ry * .08,
          ),
          fill,
        );
        break;
      case Mood.curious:
        canvas.drawPath(
          Path()
            ..moveTo(cx - rx * .1, mouthY)
            ..quadraticBezierTo(
              cx,
              mouthY + ry * .09,
              cx + rx * .1,
              mouthY - ry * .02,
            ),
          ink,
        );
        break;
      default:
        canvas.drawPath(smile(), ink);
    }
  }

  void _paintSprout(Canvas canvas, double cx, double cy, double rx, double ry) {
    final top = Offset(
      cx + math.sin(t * math.pi * 2) * rx * .02,
      cy - ry * 1.0,
    );
    final stem = Paint()
      ..color = skin.sprout
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, rx * .032)
      ..strokeCap = StrokeCap.round;
    final sway = math.sin(t * math.pi * 2 + .8) * rx * .035;
    final tip = Offset(top.dx + sway, top.dy - ry * .16);
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy + ry * .02)
        ..quadraticBezierTo(
          top.dx - sway * .4,
          top.dy - ry * .08,
          tip.dx,
          tip.dy,
        ),
      stem,
    );
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(-.5 + math.sin(t * math.pi * 2 + 1.2) * .08);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rx * .07, 0),
        width: rx * .18,
        height: rx * .085,
      ),
      Paint()..color = skin.sprout,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rx * .065, -rx * .01),
        width: rx * .11,
        height: rx * .03,
      ),
      Paint()..color = skin.light.withValues(alpha: .65),
    );
    canvas.restore();
  }

  void _spiral(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 40; i++) {
      final angle = i * .38;
      final radius = r * i / 40;
      final p = Offset(
        c.dx + math.cos(angle) * radius,
        c.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = paint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .16
        ..strokeCap = StrokeCap.round,
    );
  }

  void _heartEye(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy + r * .8)
      ..cubicTo(
        c.dx - r * 1.5,
        c.dy - r * .2,
        c.dx - r * .6,
        c.dy - r * 1.3,
        c.dx,
        c.dy - r * .5,
      )
      ..cubicTo(
        c.dx + r * .6,
        c.dy - r * 1.3,
        c.dx + r * 1.5,
        c.dy - r * .2,
        c.dx,
        c.dy + r * .8,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _paintSteam(Canvas canvas, double cx, double cy, double rx, double ry) {
    final paint = Paint()
      ..color = Palette.danger.withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final sx in [-1.0, 1.0]) {
      final base = Offset(cx + sx * rx * .72, cy - ry * .85);
      final drift = math.sin(t * math.pi * 2) * 3;
      final path = Path()
        ..moveTo(base.dx + drift * sx, base.dy)
        ..quadraticBezierTo(
          base.dx + sx * 14 + drift * sx,
          base.dy - 16,
          base.dx + drift * sx,
          base.dy - 30,
        )
        ..quadraticBezierTo(
          base.dx - sx * 12 + drift * sx,
          base.dy - 44,
          base.dx + drift * sx,
          base.dy - 54,
        );
      canvas.drawPath(path, paint);
    }
  }

  void _paintHearts(Canvas canvas, double cx, double cy, double rx, double ry) {
    final paint = Paint()..color = Palette.pinkDeep.withValues(alpha: .5);
    final pulse = .85 + .15 * math.sin(t * math.pi * 2);
    _heartEye(
      canvas,
      Offset(cx - rx * .85 * pulse, cy - ry * .72 * pulse),
      rx * .06 * pulse,
      paint,
    );
    _heartEye(
      canvas,
      Offset(cx + rx * .9 * pulse, cy - ry * .4 * pulse),
      rx * .045 * pulse,
      paint,
    );
    _heartEye(
      canvas,
      Offset(cx + rx * .74 * pulse, cy - ry * .98 * pulse),
      rx * .035 * pulse,
      paint,
    );
  }

  void _paintSleep(Canvas canvas, double cx, double cy, double rx, double ry) {
    _paintText(
      canvas,
      'z',
      Offset(cx + rx * .75, cy - ry * .95),
      rx * .16,
      Palette.lavender.withValues(alpha: .8),
    );
    _paintText(
      canvas,
      'z',
      Offset(cx + rx * .95, cy - ry * 1.15),
      rx * .21,
      Palette.lavender.withValues(alpha: .65),
    );
    _paintText(
      canvas,
      'z',
      Offset(cx + rx * 1.12, cy - ry * 1.35),
      rx * .14,
      Palette.lavender.withValues(alpha: .45),
    );
  }

  void _paintTear(Canvas canvas, double cx, double cy, double rx, double ry) {
    final wobble = 1 + .18 * math.sin(t * math.pi * 2);
    final c = Offset(cx - rx * .46 * wobble, cy + ry * .02);
    final path = Path()
      ..moveTo(c.dx, c.dy - rx * .06)
      ..quadraticBezierTo(
        c.dx + rx * .055,
        c.dy + rx * .02,
        c.dx,
        c.dy + rx * .075,
      )
      ..quadraticBezierTo(
        c.dx - rx * .055,
        c.dy + rx * .02,
        c.dx,
        c.dy - rx * .06,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = Palette.sky.withValues(alpha: .85));
  }

  void _paintSweat(Canvas canvas, double cx, double cy, double rx, double ry) {
    final wobble = 1 + .16 * math.sin(t * math.pi * 2 + .7);
    final c = Offset(cx + rx * .62 * wobble, cy - ry * .5);
    final path = Path()
      ..moveTo(c.dx, c.dy - rx * .07)
      ..quadraticBezierTo(
        c.dx + rx * .06,
        c.dy + rx * .03,
        c.dx,
        c.dy + rx * .09,
      )
      ..quadraticBezierTo(
        c.dx - rx * .06,
        c.dy + rx * .03,
        c.dx,
        c.dy - rx * .07,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = Palette.sky.withValues(alpha: .8));
  }

  void _paintDrool(Canvas canvas, double cx, double cy, double rx, double ry) {
    final drip = .7 + .3 * math.sin(t * math.pi * 2);
    final paint = Paint()
      ..color = Palette.sky.withValues(alpha: .65 * drip)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * drip
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(cx + rx * .05, cy + ry * .45)
      ..quadraticBezierTo(
        cx + rx * .07,
        cy + ry * .57,
        cx + rx * .03,
        cy + ry * (0.45 + drip * .2),
      );
    canvas.drawPath(path, paint);
  }

  void _paintQuestion(
    Canvas canvas,
    double cx,
    double cy,
    double rx,
    double ry,
  ) {
    _paintText(
      canvas,
      '?',
      Offset(cx + rx * .82, cy - ry * .75),
      rx * .22,
      Palette.inkSoft.withValues(alpha: .55),
    );
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset at,
    double size,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant SlimePainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.t != t ||
        oldDelegate.squash != squash ||
        oldDelegate.blink != blink ||
        oldDelegate.skin != skin ||
        oldDelegate.breathe != breathe ||
        oldDelegate.holding != holding;
  }
}
