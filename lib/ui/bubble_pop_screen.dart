import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/app_state.dart';
import '../core/audio_service.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

Future<void> openBubblePop(BuildContext context, AppState app) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BubblePopScreen(app: app),
    ),
  );
}

class BubblePopScreen extends StatefulWidget {
  final AppState app;

  const BubblePopScreen({super.key, required this.app});

  @override
  State<BubblePopScreen> createState() => _BubblePopScreenState();
}

class _BubblePopScreenState extends State<BubblePopScreen>
    with SingleTickerProviderStateMixin {
  final math.Random _random = math.Random();
  final List<_Bubble> _bubbles = [];
  final List<_Pop> _pops = [];
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _spawnClock = 0;
  double _timeLeft = 45;
  int _score = 0;
  bool _playing = false;
  bool _finished = false;
  bool _rewarded = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _startGame();
  }

  void _startGame() {
    setState(() {
      _bubbles.clear();
      _pops.clear();
      _score = 0;
      _timeLeft = 45;
      _playing = true;
      _finished = false;
      _rewarded = false;
      _spawnClock = 0;
    });
    _seedBubbles();
    _last = Duration.zero;
    _ticker.start();
  }

  void _seedBubbles() {
    for (var i = 0; i < 7; i++) {
      _bubbles.add(_newBubble(startY: _random.nextDouble()));
    }
  }

  _Bubble _newBubble({double? startY}) {
    final hues = [
      Palette.mint,
      Palette.pink,
      Palette.sky,
      Palette.butter,
      Palette.lavender,
      Palette.peach,
    ];
    final size = 42.0 + _random.nextDouble() * 34;
    return _Bubble(
      x: .08 + _random.nextDouble() * .84,
      y: startY ?? 1.1,
      speed: .10 + _random.nextDouble() * .12,
      size: size,
      color: hues[_random.nextInt(hues.length)],
      phase: _random.nextDouble() * math.pi * 2,
    );
  }

  void _tick(Duration elapsed) {
    if (!_playing) {
      _last = elapsed;
      return;
    }
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;

    setState(() {
      _timeLeft -= dt;
      _spawnClock += dt;
      for (final bubble in _bubbles) {
        bubble.y -= bubble.speed * dt;
        bubble.phase += dt * 1.7;
      }
      _bubbles.removeWhere((b) => b.y < -.18);
      for (final pop in _pops) {
        pop.life -= dt;
      }
      _pops.removeWhere((p) => p.life <= 0);

      if (_spawnClock > .42) {
        _spawnClock = 0;
        if (_bubbles.length < 15) {
          _bubbles.add(_newBubble());
        }
      }

      if (_timeLeft <= 0) {
        _timeLeft = 0;
        _finish();
      }
    });
  }

  void _finish() {
    if (_finished) return;
    _playing = false;
    _finished = true;
    _ticker.stop();
    if (!_rewarded) {
      _rewarded = true;
      widget.app.rewardGame(_score);
      AudioService.instance.play('sparkle');
    }
  }

  void _pop(_Bubble bubble) {
    if (!_playing) return;
    setState(() {
      _bubbles.remove(bubble);
      _score += 1;
      _pops.add(_Pop(x: bubble.x, y: bubble.y, color: bubble.color));
    });
    AudioService.instance.play('pop');
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.bgTop,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF9F3), Color(0xFFFFF2E3), Color(0xFFFBE3EC)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -80,
                left: -60,
                child: _Glow(
                  color: Palette.mint.withValues(alpha: .22),
                  size: 260,
                ),
              ),
              Positioned(
                bottom: -70,
                right: -50,
                child: _Glow(
                  color: Palette.pink.withValues(alpha: .18),
                  size: 240,
                ),
              ),
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        for (final bubble in _bubbles)
                          Positioned(
                            left:
                                bubble.x * constraints.maxWidth -
                                bubble.size / 2,
                            top:
                                bubble.y * constraints.maxHeight -
                                bubble.size / 2,
                            child: GestureDetector(
                              onTap: () => _pop(bubble),
                              child: Transform.translate(
                                offset: Offset(math.sin(bubble.phase) * 7, 0),
                                child: _BubbleView(bubble: bubble),
                              ),
                            ),
                          ),
                        for (final pop in _pops)
                          Positioned(
                            left: pop.x * constraints.maxWidth - 20,
                            top: pop.y * constraints.maxHeight - 20,
                            child: Opacity(
                              opacity: (pop.life / .6).clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: 1 + (1 - pop.life / .6) * .8,
                                child: Text(
                                  '✨',
                                  style: TextStyle(
                                    fontSize: 30,
                                    color: pop.color,
                                    shadows: const [
                                      Shadow(
                                        color: Colors.white,
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                top: 10,
                child: _TopBar(
                  score: _score,
                  timeLeft: _timeLeft,
                  onClose: () => Navigator.of(context).maybePop(),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Palette.paper.withValues(alpha: .86),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MiniMochi(
                          skin: widget.app.skin,
                          mood: Mood.excited,
                          size: 30,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _playing
                              ? 'Pop the bubbles! Mochi is cheering.'
                              : 'What a run.',
                          style: AppTheme.label(11.5, color: Palette.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!_playing || _finished)
                Positioned.fill(
                  child: Container(
                    color: Palette.ink.withValues(alpha: .22),
                    alignment: Alignment.center,
                    child: _ResultCard(
                      score: _score,
                      app: widget.app,
                      onAgain: _startGame,
                      onClose: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final int score;
  final double timeLeft;
  final VoidCallback onClose;

  const _TopBar({
    required this.score,
    required this.timeLeft,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onClose,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Palette.paper.withValues(alpha: .82),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.2),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: Palette.inkSoft,
              ),
            ),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: Palette.paper.withValues(alpha: .88),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Palette.ink.withValues(alpha: .06),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.timer_rounded, size: 15, color: Palette.peach),
              const SizedBox(width: 5),
              Text(
                '${timeLeft.ceil()}s',
                style: AppTheme.label(
                  12,
                  color: Palette.ink,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 12),
              const Text('🫧', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Text(
                '$score',
                style: AppTheme.label(
                  12,
                  color: Palette.ink,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  final int score;
  final AppState app;
  final VoidCallback onAgain;
  final VoidCallback onClose;

  const _ResultCard({
    required this.score,
    required this.app,
    required this.onAgain,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final line = score >= 18
        ? 'Bubble legend. My goo is taking notes.'
        : score >= 9
        ? 'A very respectable pop. My goo is impressed.'
        : 'We popped some bubbles. The vibes were excellent.';
    return Container(
      margin: const EdgeInsets.all(26),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Palette.paper,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Palette.ink.withValues(alpha: .14),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MiniMochi(skin: app.skin, mood: Mood.excited, size: 50),
              const SizedBox(width: 10),
              Text(
                score >= 9 ? '🏆' : '🫧',
                style: const TextStyle(fontSize: 34),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('$score bubbles', style: AppTheme.display(26)),
          const SizedBox(height: 6),
          Text(
            line,
            textAlign: TextAlign.center,
            style: AppTheme.body(13, height: 1.45, color: Palette.inkSoft),
          ),
          const SizedBox(height: 8),
          Text(
            'Joy +${(2 + score * .45).clamp(0, 12).toStringAsFixed(0)} · Bond +1',
            style: AppTheme.label(
              11,
              color: Palette.mintDeep,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: MochiButton(
              label: 'Play again',
              icon: Icons.refresh_rounded,
              onTap: onAgain,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: MochiButton(
              label: 'Back to the room',
              icon: Icons.cottage_rounded,
              primary: false,
              onTap: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble {
  final double x;
  double y;
  final double speed;
  final double size;
  final Color color;
  double phase;

  _Bubble({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.color,
    required this.phase,
  });
}

class _Pop {
  final double x;
  final double y;
  final Color color;
  double life = .6;

  _Pop({required this.x, required this.y, required this.color});
}

class _BubbleView extends StatelessWidget {
  final _Bubble bubble;

  const _BubbleView({required this.bubble});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(bubble.size),
      painter: _BubblePainter(bubble.color),
    );
  }
}

class _BubblePainter extends CustomPainter {
  final Color color;

  _BubblePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final body = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.4, -.45),
        colors: [
          Colors.white.withValues(alpha: .75),
          color.withValues(alpha: .42),
          color.withValues(alpha: .28),
        ],
        stops: const [0, .55, 1],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r - 1, body);
    canvas.drawCircle(
      center,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: .8),
    );
    canvas.drawCircle(
      Offset(r * .68, r * .62),
      r * .14,
      Paint()..color = Colors.white.withValues(alpha: .8),
    );
    canvas.drawCircle(
      Offset(r * .78, r * .8),
      r * .065,
      Paint()..color = Colors.white.withValues(alpha: .5),
    );
  }

  @override
  bool shouldRepaint(covariant _BubblePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;

  const _Glow({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size),
      ),
    );
  }
}
