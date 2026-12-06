import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'care_sheet.dart';
import 'bubble_pop_screen.dart';
import 'feed_screen.dart';
import 'widgets/common.dart';
import 'widgets/room_background.dart';
import 'widgets/slime_stage.dart';

class HomeScreen extends StatefulWidget {
  final AppState app;
  final GlobalKey<SlimeStageState> slimeKey;
  final ValueChanged<int> onTab;

  const HomeScreen({
    super.key,
    required this.app,
    required this.slimeKey,
    required this.onTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.app,
      builder: (context, _) {
        final app = widget.app;
        final compact = MediaQuery.sizeOf(context).height < 720;
        return Stack(
          children: [
            const Positioned.fill(child: RoomBackground()),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 16 : 20,
                  10,
                  compact ? 16 : 20,
                  4,
                ),
                child: Column(
                  children: [
                    _Header(app: app, onSettings: () => widget.onTab(3)),
                    SizedBox(height: compact ? 8 : 12),
                    _StatsCard(app: app, compact: compact),
                    Expanded(
                      child: SlimeStage(
                        key: widget.slimeKey,
                        app: app,
                        compact: compact,
                      ),
                    ),
                    _ActionDock(
                      onFeed: () => openFeed(context, app),
                      onChat: () => widget.onTab(1),
                      onPlay: () => openBubblePop(context, app),
                      onCare: () => showCareSheet(context, app),
                      onSleep: () {
                        app.toggleSleep();
                        widget.slimeKey.currentState?.playReaction(
                          SlimeReaction(
                            text: '',
                            particles: [app.sleeping ? '💤' : '✨'],
                          ),
                        );
                      },
                      compact: compact,
                    ),
                    SizedBox(height: compact ? 6 : 10),
                    _Footer(app: app),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final AppState app;
  final VoidCallback onSettings;

  const _Header({required this.app, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Palette.paper.withValues(alpha: .75),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.4),
          ),
          padding: const EdgeInsets.all(2),
          child: MiniMochi(skin: app.skin, mood: app.mood, size: 36),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, ${app.displayUser}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.label(11.5, color: Palette.inkSoft),
              ),
              const SizedBox(height: 1),
              Text(
                "${app.slimeName}'s room",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.display(23, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
        _MoodPill(app: app),
        const SizedBox(width: 6),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onSettings,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Palette.paper.withValues(alpha: .72),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.2),
              ),
              child: const Icon(
                Icons.tune_rounded,
                size: 18,
                color: Palette.inkSoft,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MoodPill extends StatelessWidget {
  final AppState app;

  const _MoodPill({required this.app});

  static const _faces = {
    Mood.content: '🙂',
    Mood.happy: '😊',
    Mood.excited: '🤩',
    Mood.loved: '🥰',
    Mood.curious: '🧐',
    Mood.annoyed: '😤',
    Mood.angry: '😠',
    Mood.sad: '🥺',
    Mood.scared: '😳',
    Mood.sleepy: '😴',
    Mood.hungry: '🤤',
    Mood.dizzy: '😵‍💫',
    Mood.sick: '🤢',
    Mood.eating: '😋',
  };

  @override
  Widget build(BuildContext context) {
    return SoftPill(
      text: app.moodLabel,
      color: Palette.paper.withValues(alpha: .78),
      textColor: Palette.inkSoft,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    ).withLeadingEmoji(_faces[app.mood] ?? '🙂');
  }
}

extension on SoftPill {
  Widget withLeadingEmoji(String emoji) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 4),
              this,
            ],
          ),
        ),
      ],
    );
  }
}

class _StatsCard extends StatelessWidget {
  final AppState app;
  final bool compact;

  const _StatsCard({required this.app, required this.compact});

  @override
  Widget build(BuildContext context) {
    final s = app.stats;
    return SoftCard(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 12,
      ),
      radius: 22,
      child: Row(
        children: [
          Expanded(
            child: StatMeter(
              emoji: '🍡',
              name: 'Snack',
              value: 100 - s.hunger,
              color: Palette.peach,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatMeter(
              emoji: '✨',
              name: 'Joy',
              value: s.joy,
              color: Palette.butter,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatMeter(
              emoji: '💗',
              name: 'Bond',
              value: s.bond,
              color: Palette.pinkDeep,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatMeter(
              emoji: '⚡',
              name: 'Energy',
              value: s.energy,
              color: Palette.sky,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionDock extends StatelessWidget {
  final VoidCallback onFeed;
  final VoidCallback onChat;
  final VoidCallback onPlay;
  final VoidCallback onCare;
  final VoidCallback onSleep;
  final bool compact;

  const _ActionDock({
    required this.onFeed,
    required this.onChat,
    required this.onPlay,
    required this.onCare,
    required this.onSleep,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ActionButton(
          emoji: '📷',
          label: 'Feed',
          color: Palette.peach,
          onTap: onFeed,
        ),
        _ActionButton(
          emoji: '💬',
          label: 'Talk',
          color: Palette.mint,
          onTap: onChat,
        ),
        _ActionButton(
          emoji: '🫧',
          label: 'Play',
          color: Palette.sky,
          onTap: onPlay,
        ),
        _ActionButton(
          emoji: '🧼',
          label: 'Care',
          color: Palette.lavender,
          onTap: onCare,
        ),
        _ActionButton(
          emoji: '🌙',
          label: 'Sleep',
          color: Palette.pink,
          onTap: onSleep,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(99),
              child: Ink(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .9),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: .18),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 23)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.label(
              10.5,
              color: Palette.inkSoft,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final AppState app;

  const _Footer({required this.app});

  @override
  Widget build(BuildContext context) {
    final meals = app.stats.meals;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Day ${app.stats.day}',
          style: AppTheme.label(10.5, color: Palette.inkFaint),
        ),
        const SizedBox(width: 8),
        Container(
          width: 3,
          height: 3,
          decoration: const BoxDecoration(
            color: Palette.inkFaint,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          meals == 1 ? '1 snack shared' : '$meals snacks shared',
          style: AppTheme.label(10.5, color: Palette.inkFaint),
        ),
        const SizedBox(width: 8),
        Container(
          width: 3,
          height: 3,
          decoration: const BoxDecoration(
            color: Palette.inkFaint,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${app.stats.pets} pets',
          style: AppTheme.label(10.5, color: Palette.inkFaint),
        ),
      ],
    );
  }
}
