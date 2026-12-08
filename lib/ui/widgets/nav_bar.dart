import 'package:flutter/material.dart';

import '../../core/palette.dart';

class MochiNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;

  const MochiNavBar({super.key, required this.index, required this.onChanged});

  static const _items = [
    (Icons.cottage_rounded, 'Room'),
    (Icons.chat_bubble_rounded, 'Talk'),
    (Icons.photo_library_rounded, 'Snackbook'),
    (Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: Palette.paper.withValues(alpha: .94),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: .8)),
        ),
        boxShadow: [
          BoxShadow(
            color: Palette.ink.withValues(alpha: .06),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final selected = i == index;
          return Expanded(
            child: Semantics(
              selected: selected,
              button: true,
              label: _items[i].$2,
              child: InkWell(
                onTap: () => onChanged(i),
                borderRadius: BorderRadius.circular(18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: selected
                        ? Palette.mint.withValues(alpha: .14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedScale(
                        scale: selected ? 1.12 : 1.0,
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.elasticOut,
                        child: Icon(
                          _items[i].$1,
                          size: 21,
                          color: selected ? Palette.mintDeep : Palette.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _items[i].$2,
                        style: AppTheme.label(
                          10.5,
                          color: selected ? Palette.mintDeep : Palette.inkFaint,
                          weight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
