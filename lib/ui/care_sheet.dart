import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/palette.dart';
import 'feed_screen.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

Future<void> showCareSheet(BuildContext context, AppState app) {
  return showMochiSheet(
    context: context,
    child: _CareSheet(app: app),
  );
}

class _CareSheet extends StatelessWidget {
  final AppState app;

  const _CareSheet({required this.app});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final s = app.stats;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .86,
          ),
          decoration: const BoxDecoration(
            color: Palette.paper,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SheetGrip(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    MiniMochi(skin: app.skin, mood: app.mood, size: 76),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Care for ${app.slimeName}',
                            style: AppTheme.display(22),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            app.sleeping
                                ? 'Fast asleep. Do not wake them unless you must.'
                                : 'Feeling ${app.moodLabel}. Day ${s.day} together.',
                            style: AppTheme.body(
                              12.5,
                              color: Palette.inkSoft,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SoftCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    children: [
                      _CareStat(
                        emoji: '🍡',
                        label: 'Tummy',
                        value: 100 - s.hunger,
                        color: Palette.peach,
                      ),
                      _CareStat(
                        emoji: '✨',
                        label: 'Joy',
                        value: s.joy,
                        color: Palette.butter,
                      ),
                      _CareStat(
                        emoji: '💗',
                        label: 'Bond',
                        value: s.bond,
                        color: Palette.pinkDeep,
                      ),
                      _CareStat(
                        emoji: '⚡',
                        label: 'Energy',
                        value: s.energy,
                        color: Palette.sky,
                      ),
                      _CareStat(
                        emoji: '💢',
                        label: 'Irritation',
                        value: s.irritation,
                        color: Palette.danger,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text('Little rituals', style: AppTheme.display(17)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                  childAspectRatio: 1.18,
                  children: [
                    _CareAction(
                      emoji: '🫳',
                      label: 'Pet',
                      onTap: () => app.react('rub'),
                    ),
                    _CareAction(
                      emoji: '🪶',
                      label: 'Tickle',
                      onTap: () => app.react('tickle'),
                    ),
                    _CareAction(emoji: '🧼', label: 'Bath', onTap: app.clean),
                    _CareAction(
                      emoji: app.sleeping ? '☀️' : '🌙',
                      label: app.sleeping ? 'Wake' : 'Sleep',
                      onTap: app.toggleSleep,
                    ),
                    _CareAction(
                      emoji: '🍽️',
                      label: 'Snack',
                      onTap: () => openFeed(context, app),
                    ),
                    _CareAction(
                      emoji: '🤍',
                      label: 'Forgive',
                      onTap: app.forgive,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (s.irritation >= 45)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Palette.danger.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Palette.danger.withValues(alpha: .16),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('💢', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Mochi is feeling poked-out. A head rub, a bath, or a genuine apology goes a long way. '
                            'Poking right now will probably earn you a very small, very disappointed sigh.',
                            style: AppTheme.body(
                              12,
                              color: Palette.inkSoft,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Palette.mint.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Palette.mint.withValues(alpha: .2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🌿', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Mochi is comfortable with you. Teasing works best when it is gentle and followed by something soft. '
                            'If they ask for space, that is part of the friendship too.',
                            style: AppTheme.body(
                              12,
                              color: Palette.inkSoft,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: MochiButton(
                        label: 'Give a head rub',
                        icon: Icons.pan_tool_alt_rounded,
                        onTap: () => app.react('rub'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MochiButton(
                      label: 'Close',
                      primary: false,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CareStat extends StatelessWidget {
  final String emoji;
  final String label;
  final double value;
  final Color color;

  const _CareStat({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(emoji, style: const TextStyle(fontSize: 13)),
          ),
          SizedBox(
            width: 62,
            child: Text(
              label,
              style: AppTheme.label(11, color: Palette.inkSoft),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (value / 100).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: color.withValues(alpha: .13),
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 24,
            child: Text(
              '${value.round()}',
              textAlign: TextAlign.right,
              style: AppTheme.label(10, color: Palette.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}

class _CareAction extends StatelessWidget {
  final String emoji;
  final String label;
  final VoidCallback onTap;

  const _CareAction({
    required this.emoji,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: Palette.cream,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 23)),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTheme.label(
                  11,
                  color: Palette.inkSoft,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
