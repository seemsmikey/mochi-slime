import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

class OnboardingScreen extends StatefulWidget {
  final AppState app;

  const OnboardingScreen({super.key, required this.app});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _name = TextEditingController();
  late final AnimationController _bob;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _name.dispose();
    _bob.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    if (_name.text.trim().isNotEmpty) {
      widget.app.setUserName(_name.text.trim());
    }
    widget.app.completeOnboarding();
    if (mounted) setState(() => _finishing = false);
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 760;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.bgTop, Palette.bgMid, Color(0xFFF8DDE6)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -60,
              right: -50,
              child: _Blob(
                color: Palette.mint.withValues(alpha: .18),
                size: 220,
              ),
            ),
            Positioned(
              bottom: 100,
              left: -70,
              child: _Blob(
                color: Palette.pink.withValues(alpha: .14),
                size: 240,
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(24, compact ? 10 : 24, 24, 28),
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Palette.paper.withValues(alpha: .7),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                            child: Text(
                              'a small companion',
                              style: AppTheme.label(
                                10.5,
                                color: Palette.inkSoft,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Text('🌱', style: TextStyle(fontSize: 18)),
                        ],
                      ),
                      SizedBox(height: compact ? 12 : 26),
                      AnimatedBuilder(
                        animation: _bob,
                        builder: (context, _) {
                          return Transform.translate(
                            offset: Offset(
                              0,
                              math.sin(_bob.value * math.pi * 2) * 6,
                            ),
                            child: Center(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 210,
                                    height: 210,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          Colors.white.withValues(alpha: .65),
                                          Palette.mintLight.withValues(
                                            alpha: .22,
                                          ),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: .7,
                                        ),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 200,
                                    height: 200,
                                    child: CustomPaint(
                                      painter: SlimePainter(
                                        skin: widget.app.skin,
                                        mood: Mood.happy,
                                        t: _bob.value,
                                        squash: 0,
                                        blink: 0,
                                        breathe: math.sin(
                                          _bob.value * math.pi * 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 12,
                                    right: 8,
                                    child: Text(
                                      '✨',
                                      style: TextStyle(
                                        fontSize:
                                            22 + 3 * math.sin(_bob.value * 6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: compact ? 8 : 18),
                      Text(
                        'Hi. I’m Mochi.',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(
                          compact ? 32 : 38,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'A soft little slime who lives in this room. I wobble when poked, '
                        'giggle when tickled, and get a bit huffy if you push too hard. '
                        'I also eat photos of your snacks — after a very serious examination.',
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          14,
                          height: 1.55,
                          color: Palette.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _FeatureRow(
                        emoji: '👉',
                        title: 'Tease me gently',
                        caption: 'Poke, tickle, drag, shake. I have boundaries and opinions.',
                      ),
                      const SizedBox(height: 9),
                      _FeatureRow(
                        emoji: '📷',
                        title: 'Feed me photos',
                        caption: 'Camera or library. I sniff the pixels, then take a bite.',
                      ),
                      const SizedBox(height: 9),
                      _FeatureRow(
                        emoji: '💬',
                        title: 'Talk it out',
                        caption: 'A listening ear, a breathing buddy, and a way back to the room.',
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Palette.paper.withValues(alpha: .82),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white, width: 1.3),
                          boxShadow: [
                            BoxShadow(
                              color: Palette.ink.withValues(alpha: .06),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'What should I call you?',
                              style: AppTheme.label(
                                11.5,
                                color: Palette.inkSoft,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _start(),
                              style: AppTheme.body(15),
                              decoration: InputDecoration(
                                hintText: 'Your name (or a nickname)',
                                hintStyle: AppTheme.body(
                                  14,
                                  color: Palette.inkFaint,
                                ),
                                filled: true,
                                fillColor: Palette.cream,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 13,
                                ),
                                prefixIcon: const Icon(
                                  Icons.favorite_rounded,
                                  size: 17,
                                  color: Palette.pinkDeep,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: MochiButton(
                                label: _finishing
                                    ? 'Opening the door…'
                                    : 'Come in, Mochi is waiting',
                                icon: _finishing ? null : Icons.cottage_rounded,
                                onTap: _finishing ? null : _start,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'No account. No ads. Your photos and chats stay on this device. '
                        'Mochi is a companion, not a therapist or emergency service.',
                        textAlign: TextAlign.center,
                        style: AppTheme.label(10.5, color: Palette.inkFaint),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  final double size;

  const _Blob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size),
          topRight: Radius.circular(size * .7),
          bottomLeft: Radius.circular(size * .6),
          bottomRight: Radius.circular(size),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String emoji;
  final String title;
  final String caption;

  const _FeatureRow({
    required this.emoji,
    required this.title,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.paper.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: .8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 19)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.label(
                    12.5,
                    color: Palette.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  style: AppTheme.body(
                    11.5,
                    color: Palette.inkSoft,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
