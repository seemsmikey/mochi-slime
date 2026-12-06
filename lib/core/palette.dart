import 'package:flutter/material.dart';

/// The soft, warm palette of Mochi's little room.
class Palette {
  Palette._();

  static const bgTop = Color(0xFFFFF4E1);
  static const bgMid = Color(0xFFFFE7D5);
  static const bgBottom = Color(0xFFF7D7E4);

  static const ink = Color(0xFF4B3B46);
  static const inkSoft = Color(0xFF8A7480);
  static const inkFaint = Color(0xFFB8A5AD);

  static const cream = Color(0xFFFFFBF3);
  static const paper = Color(0xFFFFFDF9);

  static const mint = Color(0xFF55C7A3);
  static const mintDeep = Color(0xFF2E9F7E);
  static const mintLight = Color(0xFFA9EBD5);

  static const pink = Color(0xFFFF9FB8);
  static const pinkDeep = Color(0xFFE56D8D);
  static const blush = Color(0xFFFFB8C7);
  static const peach = Color(0xFFFFC08A);
  static const butter = Color(0xFFFFE08A);
  static const lavender = Color(0xFFC9B6F4);
  static const sky = Color(0xFFA8D8F0);
  static const danger = Color(0xFFE2697C);

  static const card = Color(0xE6FFFDF8);
  static const cardLine = Color(0xCCFFFFFF);

  static List<Color> get roomSky => const [bgTop, bgMid, bgBottom];

  static LinearGradient get primaryButton => const LinearGradient(
    colors: [Color(0xFF69D6B2), Color(0xFF3FB392)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class SlimeSkin {
  final String id;
  final String name;
  final Color light;
  final Color mid;
  final Color deep;
  final Color blush;
  final Color sprout;
  final int bondRequired;

  const SlimeSkin({
    required this.id,
    required this.name,
    required this.light,
    required this.mid,
    required this.deep,
    required this.blush,
    required this.sprout,
    required this.bondRequired,
  });

  static const mint = SlimeSkin(
    id: 'mint',
    name: 'Mint',
    light: Color(0xFFB8F4DF),
    mid: Color(0xFF74DCB9),
    deep: Color(0xFF3AA986),
    blush: Color(0xFFFFAFC2),
    sprout: Color(0xFF3E9C6D),
    bondRequired: 0,
  );

  static const strawberry = SlimeSkin(
    id: 'strawberry',
    name: 'Strawberry',
    light: Color(0xFFFFC9D4),
    mid: Color(0xFFFF9CB3),
    deep: Color(0xFFE06C8B),
    blush: Color(0xFFFF8CA6),
    sprout: Color(0xFFC94D70),
    bondRequired: 20,
  );

  static const blueberry = SlimeSkin(
    id: 'blueberry',
    name: 'Blueberry',
    light: Color(0xFFC9DFFF),
    mid: Color(0xFF94BCF4),
    deep: Color(0xFF5A8BD6),
    blush: Color(0xFFFFB5D0),
    sprout: Color(0xFF4D74B8),
    bondRequired: 40,
  );

  static const taro = SlimeSkin(
    id: 'taro',
    name: 'Taro',
    light: Color(0xFFE3D4FF),
    mid: Color(0xFFC5ACF2),
    deep: Color(0xFF957CCB),
    blush: Color(0xFFFFB7D2),
    sprout: Color(0xFF7A5FB0),
    bondRequired: 60,
  );

  static const honey = SlimeSkin(
    id: 'honey',
    name: 'Honey',
    light: Color(0xFFFFEBB2),
    mid: Color(0xFFFFD475),
    deep: Color(0xFFE3A93E),
    blush: Color(0xFFFFB49A),
    sprout: Color(0xFFC58A2A),
    bondRequired: 80,
  );

  static const all = [mint, strawberry, blueberry, taro, honey];

  static SlimeSkin byId(String? id) {
    return all.firstWhere((s) => s.id == id, orElse: () => mint);
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Palette.mint,
        primary: Palette.mintDeep,
        secondary: Palette.pinkDeep,
        surface: Palette.cream,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: Palette.bgTop,
      fontFamily: 'Fredoka',
      fontFamilyFallback: const [
        'Segoe UI Emoji',
        'Noto Color Emoji',
        'sans-serif',
      ],
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: Palette.ink,
        displayColor: Palette.ink,
        fontFamily: 'Fredoka',
      ),
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = Palette.ink,
  }) {
    return TextStyle(
      fontFamily: 'Fredoka',
      fontFamilyFallback: const [
        'Segoe UI Emoji',
        'Noto Color Emoji',
        'sans-serif',
      ],
      fontSize: size,
      height: 1.08,
      letterSpacing: -0.4,
      fontWeight: weight,
      color: color,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = Palette.ink,
    double height = 1.4,
  }) {
    return TextStyle(
      fontFamily: 'Fredoka',
      fontFamilyFallback: const [
        'Segoe UI Emoji',
        'Noto Color Emoji',
        'sans-serif',
      ],
      fontSize: size,
      height: height,
      fontWeight: weight,
      color: color,
    );
  }

  static TextStyle label(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = Palette.inkSoft,
  }) {
    return TextStyle(
      fontFamily: 'Fredoka',
      fontFamilyFallback: const [
        'Segoe UI Emoji',
        'Noto Color Emoji',
        'sans-serif',
      ],
      fontSize: size,
      height: 1.2,
      letterSpacing: 0.2,
      fontWeight: weight,
      color: color,
    );
  }
}

class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Border? border;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 26,
    this.color,
    this.onTap,
    this.gradient,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final decor = BoxDecoration(
      color: color ?? Palette.card,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: border ?? Border.all(color: Palette.cardLine, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: Palette.ink.withValues(alpha: 0.07),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
    );

    if (onTap == null) {
      return Container(padding: padding, decoration: decor, child: child);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Ink(padding: padding, decoration: decor, child: child),
      ),
    );
  }
}
