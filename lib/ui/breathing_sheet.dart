import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

Future<void> showBreathingSheet(BuildContext context, AppState app) {
  return showMochiSheet(
    context: context,
    child: _BreathingSheet(app: app),
  );
}

class _BreathingSheet extends StatefulWidget {
  final AppState app;

  const _BreathingSheet({required this.app});

  @override
  State<_BreathingSheet> createState() => _BreathingSheetState();
}

class _BreathingSheetState extends State<_BreathingSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _cycles = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _cycles += 1);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _controller.value * 12;
    final inhale = seconds < 4;
    final hold = seconds >= 4 && seconds < 6;
    final phase = inhale
        ? 'Breathe in'
        : hold
        ? 'Hold gently'
        : 'Breathe out';
    final count = inhale
        ? (4 - seconds).ceil().clamp(1, 4)
        : hold
        ? (6 - seconds).ceil().clamp(1, 2)
        : (12 - seconds).ceil().clamp(1, 6);
    final double radius = inhale
        ? .62 + (seconds / 4) * .38
        : hold
        ? 1
        : 1 - ((seconds - 6) / 6) * .38;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      decoration: const BoxDecoration(
        color: Palette.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
        child: Column(
          children: [
            const SheetGrip(),
            const SizedBox(height: 8),
            Row(
              children: [
                MiniMochi(skin: widget.app.skin, mood: Mood.sleepy, size: 52),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Breathe with Mochi', style: AppTheme.display(21)),
                      Text(
                        'Four in. Two hold. Six out. Nothing to achieve.',
                        style: AppTheme.label(10.5, color: Palette.inkFaint),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded),
                  color: Palette.inkFaint,
                ),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return SizedBox(
                  height: 250,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Transform.scale(
                          scale: radius + i * .13,
                          child: Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: [
                                Palette.mint.withValues(alpha: .16),
                                Palette.sky.withValues(alpha: .12),
                                Palette.pink.withValues(alpha: .08),
                              ][i],
                            ),
                          ),
                        ),
                      Transform.scale(
                        scale: radius,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              center: const Alignment(-.35, -.4),
                              colors: [
                                Colors.white,
                                Palette.mintLight.withValues(alpha: .9),
                                Palette.mint.withValues(alpha: .55),
                              ],
                            ),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Palette.mintDeep.withValues(alpha: .16),
                                blurRadius: 32,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$count',
                                  style: AppTheme.display(
                                    46,
                                    color: Palette.mintDeep,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  phase,
                                  style: AppTheme.label(
                                    11.5,
                                    color: Palette.mintDeep,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            Text(
              _cycles == 0
                  ? 'Let your shoulders drop. You do not have to do this perfectly.'
                  : _cycles == 1
                  ? 'One breath. That is enough to begin with.'
                  : '${_cycles + 1} breaths. Your body is listening.',
              textAlign: TextAlign.center,
              style: AppTheme.body(13, color: Palette.inkSoft, height: 1.5),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Palette.lavender.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🫧', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'If your chest feels tight or you are panicking, keep your feet on the floor and exhale a little longer than you inhale. '
                      'If it does not ease, reach out to someone you trust or a local helpline.',
                      style: AppTheme.body(
                        11.5,
                        color: Palette.inkSoft,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: MochiButton(
                label: 'That helped',
                icon: Icons.spa_rounded,
                onTap: () {
                  widget.app.showSpeech(
                    'Good. I am proud of you for staying with your breath. We can go slowly now.',
                    duration: const Duration(seconds: 6),
                  );
                  Navigator.of(context).maybePop();
                },
              ),
            ),
            const SizedBox(height: 8),
            MochiButton(
              label: 'Maybe later',
              primary: false,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
