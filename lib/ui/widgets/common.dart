import 'package:flutter/material.dart';

import '../../core/palette.dart';

/// A soft, candy-like button used across Mochi's room.
class MochiButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool primary;
  final bool compact;
  final Widget? leading;
  final EdgeInsetsGeometry? padding;

  const MochiButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.primary = true,
    this.compact = false,
    this.leading,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final radius = BorderRadius.circular(compact ? 18 : 22);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 10)],
        if (icon != null) ...[
          Icon(
            icon,
            size: compact ? 17 : 19,
            color: primary ? Colors.white : Palette.mintDeep,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.label(
              compact ? 13.5 : 15,
              weight: FontWeight.w600,
              color: primary ? Colors.white : Palette.ink,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : .45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            padding:
                padding ??
                EdgeInsets.symmetric(
                  horizontal: compact ? 16 : 22,
                  vertical: compact ? 10 : 14,
                ),
            decoration: BoxDecoration(
              gradient: primary ? Palette.primaryButton : null,
              color: primary ? null : Palette.cream.withValues(alpha: .9),
              borderRadius: radius,
              border: primary
                  ? null
                  : Border.all(color: Colors.white, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: primary
                      ? Palette.mintDeep.withValues(alpha: .24)
                      : Palette.ink.withValues(alpha: .06),
                  blurRadius: primary ? 18 : 12,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class SoftPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final EdgeInsetsGeometry padding;

  const SoftPill({
    super.key,
    required this.text,
    this.icon,
    this.color = Colors.white,
    this.textColor = Palette.inkSoft,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: .8), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: AppTheme.label(
              11.5,
              color: textColor,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact stat readout for the top of the room.
class StatMeter extends StatelessWidget {
  final String emoji;
  final String name;
  final double value;
  final Color color;

  const StatMeter({
    super.key,
    required this.emoji,
    required this.name,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.label(11, weight: FontWeight.w600),
              ),
            ),
            Text(
              '${value.round()}',
              style: AppTheme.label(
                10.5,
                color: Palette.inkFaint,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (value / 100).clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: .16),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget? trailing;

  const SectionTitle({
    super.key,
    required this.title,
    this.caption,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.display(19)),
                if (caption != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    caption!,
                    style: AppTheme.body(
                      12.5,
                      color: Palette.inkSoft,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class SoftDivider extends StatelessWidget {
  const SoftDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 12),
      color: Palette.ink.withValues(alpha: .07),
    );
  }
}

Future<T?> showMochiSheet<T>({
  required BuildContext context,
  required Widget child,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Palette.ink.withValues(alpha: .28),
    builder: (context) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: child,
        ),
      );
    },
  );
}

class SheetGrip extends StatelessWidget {
  const SheetGrip({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 42,
        height: 5,
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        decoration: BoxDecoration(
          color: Palette.ink.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}
