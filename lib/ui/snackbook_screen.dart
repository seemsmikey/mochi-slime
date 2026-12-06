import 'dart:io';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

class SnackbookScreen extends StatelessWidget {
  final AppState app;
  final VoidCallback onOpenFeed;

  const SnackbookScreen({
    super.key,
    required this.app,
    required this.onOpenFeed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final meals = app.meals.reversed.toList();
        final best = meals.isEmpty
            ? 0.0
            : meals.map((m) => m.score).reduce((a, b) => a > b ? a : b);
        final average = meals.isEmpty
            ? 0.0
            : meals.map((m) => m.score).reduce((a, b) => a + b) / meals.length;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.bgTop, Palette.bgMid, Color(0xFFF7DFE7)],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'The Snackbook',
                                style: AppTheme.display(25),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Every photo Mochi has bravely eaten.',
                                style: AppTheme.label(
                                  11,
                                  color: Palette.inkFaint,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: onOpenFeed,
                          tooltip: 'Feed Mochi',
                          icon: const Icon(Icons.add_a_photo_rounded),
                          color: Palette.mintDeep,
                          style: IconButton.styleFrom(
                            backgroundColor: Palette.paper.withValues(
                              alpha: .8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                    child: SoftCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          _Summary(
                            emoji: '🍽️',
                            label: 'meals',
                            value: '${meals.length}',
                          ),
                          const _SummaryDivider(),
                          _Summary(
                            emoji: '🌟',
                            label: 'best',
                            value: meals.isEmpty
                                ? '—'
                                : '${(best * 100).round()}',
                          ),
                          const _SummaryDivider(),
                          _Summary(
                            emoji: '📈',
                            label: 'average',
                            value: meals.isEmpty
                                ? '—'
                                : '${(average * 100).round()}',
                          ),
                          const _SummaryDivider(),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bond',
                                  style: AppTheme.label(
                                    10,
                                    color: Palette.inkFaint,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${app.stats.bond.round()}',
                                  style: AppTheme.display(20),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (meals.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MiniMochi(
                            skin: app.skin,
                            mood: Mood.hungry,
                            size: 150,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'The pages are still empty',
                            style: AppTheme.display(21),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Show Mochi a photo of your next snack. They will examine it, '
                            'give it a very serious taste guess, and save the memory here.',
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              13,
                              height: 1.5,
                              color: Palette.inkSoft,
                            ),
                          ),
                          const SizedBox(height: 18),
                          MochiButton(
                            label: 'Feed the first snack',
                            icon: Icons.photo_camera_rounded,
                            onTap: onOpenFeed,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 26),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: .8,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final meal = meals[index];
                        return _MealCard(
                          app: app,
                          meal: meal,
                          onTap: () =>
                              _showMeal(context, app, meal, onOpenFeed),
                        );
                      }, childCount: meals.length),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMeal(
    BuildContext context,
    AppState app,
    MealRecord meal,
    VoidCallback onOpenFeed,
  ) {
    showMochiSheet(
      context: context,
      child: Container(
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
              if (meal.photoPath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.file(
                    File(meal.photoPath!),
                    height: 260,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 180,
                      color: Palette.mintLight.withValues(alpha: .3),
                      child: const Center(
                        child: Text('🖼️', style: TextStyle(fontSize: 44)),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(meal.emoji, style: const TextStyle(fontSize: 30)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(meal.label, style: AppTheme.display(20)),
                        const SizedBox(height: 3),
                        Text(
                          '${meal.verdict} · ${_date(meal.at)}',
                          style: AppTheme.label(11, color: Palette.inkFaint),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: meal.score.clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: Palette.mint.withValues(alpha: .12),
                  color: meal.score >= .5 ? Palette.mint : Palette.peach,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${(meal.score * 100).round()} / 100 goo approval',
                style: AppTheme.label(10.5, color: Palette.inkFaint),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: MochiButton(
                      label: 'Feed another',
                      icon: Icons.add_a_photo_rounded,
                      onTap: () {
                        Navigator.of(context).maybePop();
                        onOpenFeed();
                      },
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
      ),
    );
  }

  static String _date(DateTime at) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[at.month - 1]} ${at.day}';
  }
}

class _Summary extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;

  const _Summary({
    required this.emoji,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 11)),
              const SizedBox(width: 4),
              Text(label, style: AppTheme.label(10, color: Palette.inkFaint)),
            ],
          ),
          const SizedBox(height: 3),
          Text(value, style: AppTheme.display(20)),
        ],
      ),
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  const _SummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Palette.ink.withValues(alpha: .07),
    );
  }
}

class _MealCard extends StatelessWidget {
  final AppState app;
  final MealRecord meal;
  final VoidCallback onTap;

  const _MealCard({required this.app, required this.meal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: Palette.paper.withValues(alpha: .92),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 1.3),
            boxShadow: [
              BoxShadow(
                color: Palette.ink.withValues(alpha: .06),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(23),
                  ),
                  child: meal.photoPath != null
                      ? Image.file(
                          File(meal.photoPath!),
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _fallback(),
                        )
                      : _fallback(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.label(
                        12,
                        color: Palette.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: meal.score.clamp(0.0, 1.0),
                              minHeight: 5,
                              backgroundColor: Palette.mint.withValues(
                                alpha: .12,
                              ),
                              color: meal.score >= .5
                                  ? Palette.mint
                                  : Palette.peach,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(meal.emoji, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: double.infinity,
      color: Palette.mintLight.withValues(alpha: .3),
      child: Center(
        child: Text(meal.emoji, style: const TextStyle(fontSize: 38)),
      ),
    );
  }
}
