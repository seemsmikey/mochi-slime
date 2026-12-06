import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'models.dart';

enum FoodCategory {
  fruit,
  berry,
  citrus,
  veggie,
  leafy,
  dessert,
  bakery,
  savory,
  fried,
  drink,
  snack,
  spicy,
  mystery,
  inedible,
}

class FoodTaste {
  final double sweet;
  final double sour;
  final double bitter;
  final double spicy;
  final double salty;
  final double umami;
  final double fresh;
  final double crunch;
  final double filling;

  const FoodTaste({
    this.sweet = 0,
    this.sour = 0,
    this.bitter = 0,
    this.spicy = 0,
    this.salty = 0,
    this.umami = 0,
    this.fresh = 0,
    this.crunch = 0,
    this.filling = 0,
  });

  FoodTaste adjusted({
    double sweet = 0,
    double sour = 0,
    double bitter = 0,
    double spicy = 0,
    double salty = 0,
    double umami = 0,
    double fresh = 0,
    double crunch = 0,
    double filling = 0,
  }) {
    return FoodTaste(
      sweet: (this.sweet + sweet).clamp(0.0, 1.0).toDouble(),
      sour: (this.sour + sour).clamp(0.0, 1.0).toDouble(),
      bitter: (this.bitter + bitter).clamp(0.0, 1.0).toDouble(),
      spicy: (this.spicy + spicy).clamp(0.0, 1.0).toDouble(),
      salty: (this.salty + salty).clamp(0.0, 1.0).toDouble(),
      umami: (this.umami + umami).clamp(0.0, 1.0).toDouble(),
      fresh: (this.fresh + fresh).clamp(0.0, 1.0).toDouble(),
      crunch: (this.crunch + crunch).clamp(0.0, 1.0).toDouble(),
      filling: (this.filling + filling).clamp(0.0, 1.0).toDouble(),
    );
  }

  List<MapEntry<String, double>> get strongest {
    final entries = <MapEntry<String, double>>[
      MapEntry('sweet', sweet),
      MapEntry('sour', sour),
      MapEntry('bitter', bitter),
      MapEntry('spicy', spicy),
      MapEntry('salty', salty),
      MapEntry('savoury', umami),
      MapEntry('fresh', fresh),
      MapEntry('crunchy', crunch),
    ];
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }
}

class FoodAnalysis {
  final String label;
  final String emoji;
  final FoodCategory category;
  final FoodTaste taste;
  final List<String> observations;
  final String note;
  final double confidence;
  final bool edible;
  final String? sourceName;
  final double brightness;
  final double saturation;

  const FoodAnalysis({
    required this.label,
    required this.emoji,
    required this.category,
    required this.taste,
    required this.observations,
    required this.note,
    required this.confidence,
    required this.edible,
    this.sourceName,
    required this.brightness,
    required this.saturation,
  });
}

class FoodVerdict {
  final double score;
  final String title;
  final String line;
  final String emoji;
  final Mood mood;
  final List<String> particles;
  final String sound;
  final bool accepted;

  const FoodVerdict({
    required this.score,
    required this.title,
    required this.line,
    required this.emoji,
    required this.mood,
    required this.particles,
    required this.sound,
    required this.accepted,
  });
}

class _FoodHint {
  final FoodCategory category;
  final String label;
  final String emoji;
  final FoodTaste taste;

  const _FoodHint(this.category, this.label, this.emoji, this.taste);
}

/// A playful, local-only "food exam". It reads colour, brightness and texture
/// cues, then turns them into a taste guess. No photos ever leave the device.
class FoodAnalyzer {
  FoodAnalyzer._();

  static final Map<String, _FoodHint> _wordHints = {
    // fruit
    'apple': const _FoodHint(
      FoodCategory.fruit,
      'a crisp apple',
      '🍎',
      FoodTaste(sweet: .75, sour: .4, fresh: .85, crunch: .7, filling: .4),
    ),
    'banana': const _FoodHint(
      FoodCategory.fruit,
      'a soft banana',
      '🍌',
      FoodTaste(sweet: .85, fresh: .6, filling: .4),
    ),
    'orange': const _FoodHint(
      FoodCategory.citrus,
      'a juicy orange',
      '🍊',
      FoodTaste(sweet: .6, sour: .8, fresh: .9, filling: .35),
    ),
    'strawberry': const _FoodHint(
      FoodCategory.berry,
      'a ripe strawberry',
      '🍓',
      FoodTaste(sweet: .75, sour: .5, fresh: .9, filling: .25),
    ),
    'blueberry': const _FoodHint(
      FoodCategory.berry,
      'a tiny blueberry',
      '🫐',
      FoodTaste(sweet: .6, sour: .55, fresh: .9, filling: .2),
    ),
    'grape': const _FoodHint(
      FoodCategory.fruit,
      'a little bunch of grapes',
      '🍇',
      FoodTaste(sweet: .8, sour: .35, fresh: .85, filling: .3),
    ),
    'watermelon': const _FoodHint(
      FoodCategory.fruit,
      'a slice of watermelon',
      '🍉',
      FoodTaste(sweet: .85, fresh: .95, filling: .45),
    ),
    'mango': const _FoodHint(
      FoodCategory.fruit,
      'a golden mango',
      '🥭',
      FoodTaste(sweet: .95, sour: .2, fresh: .85, filling: .4),
    ),
    'pineapple': const _FoodHint(
      FoodCategory.citrus,
      'a spiky pineapple',
      '🍍',
      FoodTaste(sweet: .7, sour: .75, fresh: .8, crunch: .4),
    ),
    'lemon': const _FoodHint(
      FoodCategory.citrus,
      'a very honest lemon',
      '🍋',
      FoodTaste(sweet: .2, sour: 1, fresh: .85),
    ),
    'lime': const _FoodHint(
      FoodCategory.citrus,
      'a tiny lime',
      '🍋',
      FoodTaste(sweet: .2, sour: .95, fresh: .85),
    ),
    'avocado': const _FoodHint(
      FoodCategory.fruit,
      'a creamy avocado',
      '🥑',
      FoodTaste(sweet: .1, fresh: .7, filling: .8, umami: .2),
    ),
    // veggies
    'broccoli': const _FoodHint(
      FoodCategory.veggie,
      'a little tree of broccoli',
      '🥦',
      FoodTaste(bitter: .35, fresh: .9, crunch: .6, filling: .5),
    ),
    'carrot': const _FoodHint(
      FoodCategory.veggie,
      'a crunchy carrot',
      '🥕',
      FoodTaste(sweet: .35, fresh: .8, crunch: .85, filling: .45),
    ),
    'salad': const _FoodHint(
      FoodCategory.leafy,
      'a fresh salad',
      '🥗',
      FoodTaste(bitter: .3, fresh: .95, crunch: .5, filling: .35),
    ),
    'cucumber': const _FoodHint(
      FoodCategory.veggie,
      'a cool cucumber',
      '🥒',
      FoodTaste(fresh: .95, crunch: .6, filling: .25),
    ),
    'tomato': const _FoodHint(
      FoodCategory.veggie,
      'a shiny tomato',
      '🍅',
      FoodTaste(sweet: .35, sour: .4, umami: .3, fresh: .8, filling: .3),
    ),
    'potato': const _FoodHint(
      FoodCategory.veggie,
      'a humble potato',
      '🥔',
      FoodTaste(salty: .1, umami: .2, filling: .85),
    ),
    'pepper': const _FoodHint(
      FoodCategory.spicy,
      'a pepper with opinions',
      '🌶️',
      FoodTaste(spicy: .8, fresh: .6, crunch: .5, filling: .3),
    ),
    'onion': const _FoodHint(
      FoodCategory.veggie,
      'an onion',
      '🧅',
      FoodTaste(bitter: .4, spicy: .3, fresh: .6, crunch: .5),
    ),
    // meals
    'pizza': const _FoodHint(
      FoodCategory.savory,
      'a warm slice of pizza',
      '🍕',
      FoodTaste(salty: .75, umami: .9, crunch: .5, filling: .85),
    ),
    'burger': const _FoodHint(
      FoodCategory.savory,
      'a tall burger',
      '🍔',
      FoodTaste(salty: .7, umami: .85, filling: .95),
    ),
    'sandwich': const _FoodHint(
      FoodCategory.bakery,
      'a neat little sandwich',
      '🥪',
      FoodTaste(salty: .5, umami: .55, fresh: .45, filling: .7),
    ),
    'pasta': const _FoodHint(
      FoodCategory.savory,
      'a cosy bowl of pasta',
      '🍝',
      FoodTaste(salty: .5, umami: .7, filling: .9),
    ),
    'noodle': const _FoodHint(
      FoodCategory.savory,
      'a tangle of noodles',
      '🍜',
      FoodTaste(salty: .6, umami: .75, spicy: .2, filling: .85),
    ),
    'ramen': const _FoodHint(
      FoodCategory.savory,
      'a steaming bowl of ramen',
      '🍜',
      FoodTaste(salty: .65, umami: .85, spicy: .3, filling: .9),
    ),
    'rice': const _FoodHint(
      FoodCategory.savory,
      'a warm bowl of rice',
      '🍚',
      FoodTaste(salty: .15, umami: .2, filling: .9),
    ),
    'curry': const _FoodHint(
      FoodCategory.spicy,
      'a fragrant curry',
      '🍛',
      FoodTaste(salty: .5, umami: .8, spicy: .55, filling: .9),
    ),
    'biryani': const _FoodHint(
      FoodCategory.spicy,
      'a celebratory biryani',
      '🍛',
      FoodTaste(salty: .5, umami: .85, spicy: .55, filling: .95),
    ),
    'dosa': const _FoodHint(
      FoodCategory.savory,
      'a golden dosa',
      '🥞',
      FoodTaste(salty: .45, umami: .5, crunch: .7, filling: .7),
    ),
    'idli': const _FoodHint(
      FoodCategory.savory,
      'a soft little idli',
      '🍥',
      FoodTaste(sour: .2, fresh: .4, filling: .65),
    ),
    'samosa': const _FoodHint(
      FoodCategory.fried,
      'a crispy samosa',
      '🥟',
      FoodTaste(salty: .6, umami: .6, spicy: .35, crunch: .9, filling: .7),
    ),
    'sushi': const _FoodHint(
      FoodCategory.savory,
      'a neat piece of sushi',
      '🍣',
      FoodTaste(salty: .4, umami: .8, fresh: .6, filling: .55),
    ),
    'taco': const _FoodHint(
      FoodCategory.savory,
      'a crunchy taco',
      '🌮',
      FoodTaste(salty: .6, umami: .65, spicy: .35, crunch: .7, filling: .75),
    ),
    'soup': const _FoodHint(
      FoodCategory.drink,
      'a warm bowl of soup',
      '🥣',
      FoodTaste(salty: .5, umami: .65, fresh: .4, filling: .6),
    ),
    'egg': const _FoodHint(
      FoodCategory.savory,
      'a sunny egg',
      '🍳',
      FoodTaste(salty: .25, umami: .5, fresh: .2, filling: .65),
    ),
    'cheese': const _FoodHint(
      FoodCategory.savory,
      'a piece of cheese',
      '🧀',
      FoodTaste(salty: .6, umami: .85, filling: .6),
    ),
    'chicken': const _FoodHint(
      FoodCategory.savory,
      'something chicken-y',
      '🍗',
      FoodTaste(salty: .45, umami: .8, filling: .85),
    ),
    'fish': const _FoodHint(
      FoodCategory.savory,
      'a shiny little fish',
      '🐟',
      FoodTaste(salty: .35, umami: .75, fresh: .5, filling: .7),
    ),
    // sweets and snacks
    'cake': const _FoodHint(
      FoodCategory.dessert,
      'a soft slice of cake',
      '🍰',
      FoodTaste(sweet: .95, fresh: .15, filling: .65),
    ),
    'cookie': const _FoodHint(
      FoodCategory.dessert,
      'a crumbly cookie',
      '🍪',
      FoodTaste(sweet: .8, crunch: .7, filling: .45),
    ),
    'donut': const _FoodHint(
      FoodCategory.dessert,
      'a glossy donut',
      '🍩',
      FoodTaste(sweet: .95, crunch: .35, filling: .6),
    ),
    'ice cream': const _FoodHint(
      FoodCategory.dessert,
      'a cold little scoop of ice cream',
      '🍨',
      FoodTaste(sweet: .9, fresh: .3, filling: .5),
    ),
    'chocolate': const _FoodHint(
      FoodCategory.dessert,
      'a square of chocolate',
      '🍫',
      FoodTaste(sweet: .7, bitter: .35, filling: .6),
    ),
    'candy': const _FoodHint(
      FoodCategory.dessert,
      'a bright little candy',
      '🍬',
      FoodTaste(sweet: 1, crunch: .3, filling: .15),
    ),
    'bread': const _FoodHint(
      FoodCategory.bakery,
      'a warm piece of bread',
      '🍞',
      FoodTaste(salty: .25, umami: .3, crunch: .25, filling: .8),
    ),
    'fries': const _FoodHint(
      FoodCategory.fried,
      'a pile of golden fries',
      '🍟',
      FoodTaste(salty: .85, umami: .5, crunch: .7, filling: .6),
    ),
    'chips': const _FoodHint(
      FoodCategory.snack,
      'a crunchy chip',
      '🥔',
      FoodTaste(salty: .9, umami: .4, crunch: .95, filling: .4),
    ),
    'popcorn': const _FoodHint(
      FoodCategory.snack,
      'a cloud of popcorn',
      '🍿',
      FoodTaste(salty: .5, crunch: .8, filling: .3),
    ),
    'coffee': const _FoodHint(
      FoodCategory.drink,
      'a dark cup of coffee',
      '☕',
      FoodTaste(bitter: .8, fresh: .1, filling: .2),
    ),
    'tea': const _FoodHint(
      FoodCategory.drink,
      'a warm cup of tea',
      '🍵',
      FoodTaste(bitter: .35, fresh: .3, filling: .15),
    ),
    'juice': const _FoodHint(
      FoodCategory.drink,
      'a glass of juice',
      '🧃',
      FoodTaste(sweet: .75, sour: .35, fresh: .6, filling: .2),
    ),
    'soda': const _FoodHint(
      FoodCategory.drink,
      'a fizzy drink',
      '🥤',
      FoodTaste(sweet: .85, sour: .2, crunch: .2, filling: .15),
    ),
    'water': const _FoodHint(
      FoodCategory.drink,
      'a glass of water',
      '💧',
      FoodTaste(fresh: 1, filling: .1),
    ),
    'milk': const _FoodHint(
      FoodCategory.drink,
      'a glass of milk',
      '🥛',
      FoodTaste(sweet: .35, fresh: .5, filling: .35),
    ),
    'honey': const _FoodHint(
      FoodCategory.dessert,
      'a golden spoon of honey',
      '🍯',
      FoodTaste(sweet: .95, filling: .4),
    ),
    'pickle': const _FoodHint(
      FoodCategory.spicy,
      'a bold little pickle',
      '🥒',
      FoodTaste(sour: .7, salty: .7, spicy: .35, crunch: .7),
    ),
  };

  static final Map<String, String> _objectHints = {
    'selfie': 'a lovely human',
    'person': 'a lovely human',
    'me': 'a lovely human',
    'cat': 'a small furry creature',
    'dog': 'a small furry creature',
    'puppy': 'a small furry creature',
    'kitten': 'a small furry creature',
    'screen': 'a glowing rectangle',
    'laptop': 'a glowing rectangle',
    'monitor': 'a glowing rectangle',
    'phone': 'a glowing rectangle',
    'wall': 'a very flat wall',
    'sky': 'a very big sky',
    'cloud': 'a very big sky',
    'car': 'a shiny machine',
    'plant': 'a plant, possibly a friend',
    'flower': 'a plant, possibly a friend',
    'book': 'a stack of words',
    'shoe': 'a shoe. Bold choice.',
    'toy': 'a toy, technically',
  };

  static FoodAnalysis analyze(Uint8List bytes, {String? sourceName}) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }

    final name = (sourceName ?? '').toLowerCase();
    final hintKey = _findHint(name);
    final objectKey = _findObjectHint(name);

    if (decoded == null) {
      return FoodAnalysis(
        label: hintKey != null
            ? _wordHints[hintKey]!.label
            : 'a blurry little mystery',
        emoji: hintKey != null ? _wordHints[hintKey]!.emoji : '🫧',
        category: hintKey != null
            ? _wordHints[hintKey]!.category
            : FoodCategory.mystery,
        taste: hintKey != null
            ? _wordHints[hintKey]!.taste
            : const FoodTaste(sweet: .2, fresh: .2, crunch: .2),
        observations: const [
          'It is a little too fuzzy for my slime eyes.',
          'I am going to guess with my heart instead.',
        ],
        note: 'Squint, sniff, trust your goo.',
        confidence: .25,
        edible: hintKey != null,
        sourceName: sourceName,
        brightness: .5,
        saturation: .3,
      );
    }

    final small = img.copyResize(
      decoded,
      width: 76,
      height: 76,
      interpolation: img.Interpolation.average,
    );
    final metrics = _measure(small);

    _FoodHint? hint;
    if (hintKey != null) hint = _wordHints[hintKey];

    final visualCategory = _guessCategory(metrics);
    final category = hint?.category ?? visualCategory;
    final confidence = hint != null
        ? 0.88
        : _confidence(metrics, visualCategory);
    final taste = (hint?.taste ?? _baseTaste(visualCategory)).adjusted(
      sweet: _sweetAdjust(metrics),
      sour: _sourAdjust(metrics),
      bitter: metrics.brightness < .3 ? .08 : 0,
      fresh: metrics.greenRatio * .12,
      crunch: metrics.edge * .22,
      umami: metrics.brownRatio * .12,
      filling: metrics.edge < .06 ? .08 : 0,
    );

    final isObject = objectKey != null;
    final edible = !isObject && category != FoodCategory.inedible;

    final colorWord = _colorName(metrics);
    final textureWord = _textureName(metrics);
    final scent = _scentFor(category);

    final observations = <String>[
      hint != null
          ? 'Oh! That looks like ${hint.label}. It is $colorWord and $textureWord.'
          : 'Hmm. $colorWord, $textureWord... my goo is reading the vibes.',
      'Sniff sniff... $scent.',
      if (isObject)
        'Wait. That is $objectKey, is it not? That is not a snack, that is a whole friend.'
      else if (category == FoodCategory.inedible)
        'I am getting "do not eat this" energy. My goo is very clear about it.'
      else
        'My taste buds are guessing ${_tasteWord(taste)}.',
    ];

    return FoodAnalysis(
      label: hint?.label ?? _labelFor(category, colorWord),
      emoji: hint?.emoji ?? _emojiFor(category, metrics),
      category: category,
      taste: taste,
      observations: observations,
      note: _noteFor(category, metrics),
      confidence: confidence,
      edible: edible,
      sourceName: sourceName,
      brightness: metrics.brightness,
      saturation: metrics.saturation,
    );
  }

  static String? _findHint(String name) {
    String? best;
    for (final key in _wordHints.keys) {
      if (name.contains(key) && (best == null || key.length > best.length)) {
        best = key;
      }
    }
    return best;
  }

  static String? _findObjectHint(String name) {
    for (final entry in _objectHints.entries) {
      if (name.contains(entry.key)) return entry.value;
    }
    return null;
  }

  static _Metrics _measure(img.Image image) {
    final hueBins = List<double>.filled(12, 0);
    var totalWeight = 0.0;
    var sumR = 0.0, sumG = 0.0, sumB = 0.0;
    var sumL = 0.0, sumS = 0.0;
    var edges = 0.0, edgeSamples = 0;
    var green = 0.0,
        red = 0.0,
        orange = 0.0,
        yellow = 0.0,
        blue = 0.0,
        purple = 0.0,
        brown = 0.0,
        white = 0.0,
        dark = 0.0;
    var bright = 0.0;

    final luma = List<double>.filled(image.width * image.height, 0);

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final p = image.getPixel(x, y);
        final r = p.r / 255.0;
        final g = p.g / 255.0;
        final b = p.b / 255.0;
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final delta = maxC - minC;
        final l = .2126 * r + .7152 * g + .0722 * b;
        final s = maxC == 0 ? 0.0 : delta / maxC;
        final cx = (x - image.width / 2) / image.width;
        final cy = (y - image.height / 2) / image.height;
        final centerBias = 1.6 - (cx * cx + cy * cy) * 2.4;
        final w = centerBias.clamp(.35, 1.6).toDouble();

        luma[y * image.width + x] = l;
        totalWeight += w;
        sumR += r * w;
        sumG += g * w;
        sumB += b * w;
        sumL += l * w;
        sumS += s * w;

        if (s > .12) {
          var h = 0.0;
          if (maxC == r) {
            h = ((g - b) / delta) % 6;
          } else if (maxC == g) {
            h = (b - r) / delta + 2;
          } else {
            h = (r - g) / delta + 4;
          }
          h *= 60;
          if (h < 0) h += 360;
          final bin = (h / 30).floor().clamp(0, 11).toInt();
          hueBins[bin] += s * w;
        }

        if (l < .22) dark += w;
        if (l > .78 && s < .3) white += w;
        if (s > .18) {
          if (r > g && g >= b) {
            if (r > .65 && g < .55 && b < .4) red += w;
            if (r > .6 && g > .35 && g < .72 && b < .35) orange += w;
            if (r > .55 && g > .5 && b < .35 && l > .45) yellow += w;
          }
          if (g > r && g > b) green += w;
          if (b > r && b > g) blue += w;
          if (r > .45 && b > .45 && g < .55) purple += w;
        }
        if (r > g && g > b && r < .68 && l < .58 && s < .72 && s > .16) {
          brown += w;
        }
        if (l > .6 && s > .3) bright += w;
      }
    }

    for (var y = 0; y < image.height - 1; y++) {
      for (var x = 0; x < image.width - 1; x++) {
        final i = y * image.width + x;
        final d =
            (luma[i] - luma[i + 1]).abs() +
            (luma[i] - luma[i + image.width]).abs();
        edges += d;
        edgeSamples++;
      }
    }

    final avgL = sumL / totalWeight;
    final avgS = sumS / totalWeight;
    var bestBin = 0;
    for (var i = 1; i < hueBins.length; i++) {
      if (hueBins[i] > hueBins[bestBin]) bestBin = i;
    }
    final totalHue = hueBins
        .reduce((a, b) => a + b)
        .clamp(.0001, double.infinity)
        .toDouble();

    return _Metrics(
      brightness: avgL,
      saturation: avgS,
      edge: (edges / math.max(1, edgeSamples)).clamp(0.0, 1.0).toDouble(),
      dominantHue: (bestBin * 30 + 15).toDouble(),
      greenRatio: green / totalWeight,
      redRatio: red / totalWeight,
      orangeRatio: orange / totalWeight,
      yellowRatio: yellow / totalWeight,
      blueRatio: blue / totalWeight,
      purpleRatio: purple / totalWeight,
      brownRatio: brown / totalWeight,
      whiteRatio: white / totalWeight,
      darkRatio: dark / totalWeight,
      brightRatio: bright / totalWeight,
      hueConcentration: hueBins[bestBin] / totalHue,
      r: sumR / totalWeight,
      g: sumG / totalWeight,
      b: sumB / totalWeight,
    );
  }

  static FoodCategory _guessCategory(_Metrics m) {
    if (m.saturation < .09 &&
        m.edge > .015 &&
        m.edge < .09 &&
        m.brightness > .45) {
      return FoodCategory.inedible; // walls, paper, pale screens
    }
    if (m.blueRatio > .34 && m.saturation > .35) {
      return m.edge < .05 ? FoodCategory.drink : FoodCategory.mystery;
    }
    if (m.blueRatio > .3 && m.brownRatio < .08 && m.greenRatio < .15) {
      return m.saturation < .25 ? FoodCategory.inedible : FoodCategory.dessert;
    }
    if (m.greenRatio > .3) {
      return m.edge < .085 ? FoodCategory.leafy : FoodCategory.veggie;
    }
    if (m.redRatio + m.purpleRatio > .27) {
      if (m.brightness > .42 && m.edge < .11) return FoodCategory.berry;
      return FoodCategory.fruit;
    }
    if (m.orangeRatio + m.yellowRatio > .3) {
      if (m.edge < .09) return FoodCategory.citrus;
      if (m.brownRatio > .2 || m.edge > .2) return FoodCategory.fried;
      return FoodCategory.fruit;
    }
    if (m.brownRatio > .24) {
      if (m.edge > .17) return FoodCategory.savory;
      if (m.brightness > .5) return FoodCategory.bakery;
      return FoodCategory.dessert;
    }
    if (m.whiteRatio > .25) {
      if (m.edge < .07) return FoodCategory.bakery;
      if (m.brightRatio > .12) return FoodCategory.dessert;
    }
    if (m.darkRatio > .45) return FoodCategory.savory;
    if (m.hueConcentration > .62 && m.saturation > .5) {
      return FoodCategory.dessert;
    }
    if (m.edge > .22) return FoodCategory.snack;
    return FoodCategory.mystery;
  }

  static double _confidence(_Metrics m, FoodCategory category) {
    if (category == FoodCategory.mystery || category == FoodCategory.inedible) {
      return .38;
    }
    var c = .52;
    if (m.hueConcentration > .5) c += .1;
    if (m.saturation > .45) c += .08;
    if (m.edge > .12) c += .05;
    return c.clamp(.35, .78).toDouble();
  }

  static FoodTaste _baseTaste(FoodCategory category) {
    switch (category) {
      case FoodCategory.fruit:
        return const FoodTaste(
          sweet: .75,
          sour: .3,
          fresh: .8,
          crunch: .25,
          filling: .35,
        );
      case FoodCategory.berry:
        return const FoodTaste(
          sweet: .65,
          sour: .5,
          fresh: .9,
          crunch: .15,
          filling: .3,
        );
      case FoodCategory.citrus:
        return const FoodTaste(
          sweet: .5,
          sour: .9,
          fresh: .85,
          crunch: .15,
          filling: .25,
        );
      case FoodCategory.veggie:
        return const FoodTaste(
          sweet: .15,
          bitter: .25,
          fresh: .9,
          crunch: .55,
          filling: .45,
        );
      case FoodCategory.leafy:
        return const FoodTaste(bitter: .4, fresh: .95, crunch: .3, filling: .3);
      case FoodCategory.dessert:
        return const FoodTaste(
          sweet: .95,
          fresh: .15,
          crunch: .3,
          filling: .55,
        );
      case FoodCategory.bakery:
        return const FoodTaste(
          sweet: .45,
          salty: .3,
          umami: .35,
          fresh: .25,
          crunch: .45,
          filling: .8,
        );
      case FoodCategory.savory:
        return const FoodTaste(
          salty: .6,
          umami: .8,
          spicy: .2,
          fresh: .35,
          filling: .8,
        );
      case FoodCategory.fried:
        return const FoodTaste(
          salty: .8,
          umami: .7,
          fresh: .2,
          crunch: .8,
          filling: .7,
        );
      case FoodCategory.drink:
        return const FoodTaste(
          sweet: .4,
          sour: .2,
          bitter: .15,
          fresh: .6,
          filling: .2,
        );
      case FoodCategory.snack:
        return const FoodTaste(
          salty: .7,
          umami: .5,
          fresh: .2,
          crunch: .85,
          filling: .35,
        );
      case FoodCategory.spicy:
        return const FoodTaste(
          spicy: .9,
          salty: .5,
          umami: .6,
          fresh: .3,
          filling: .6,
        );
      case FoodCategory.inedible:
        return const FoodTaste(bitter: .5, fresh: .05);
      case FoodCategory.mystery:
        return const FoodTaste(sweet: .2, sour: .2, crunch: .2, fresh: .25);
    }
  }

  static double _sweetAdjust(_Metrics m) {
    var v = 0.0;
    if (m.dominantHue < 45 || m.dominantHue > 320) v += .08;
    if (m.brightness > .55) v += .05;
    if (m.brownRatio > .2) v += .06;
    return v;
  }

  static double _sourAdjust(_Metrics m) {
    var v = 0.0;
    if (m.dominantHue >= 45 && m.dominantHue < 70) v += .12;
    if (m.dominantHue >= 70 && m.dominantHue < 150) v += .07;
    return v;
  }

  static String _colorName(_Metrics m) {
    if (m.brownRatio > .3) return 'warm brown';
    if (m.greenRatio > .3) return 'leafy green';
    if (m.redRatio > .22) return 'ruby red';
    if (m.orangeRatio > .22) return 'sunset orange';
    if (m.yellowRatio > .22) return 'sunshine yellow';
    if (m.purpleRatio > .18) return 'deep purple';
    if (m.blueRatio > .22) return 'cool blue';
    if (m.whiteRatio > .3) return 'soft cream';
    if (m.brightness < .25) return 'shadowy dark';
    return 'somewhere between peach and apricot';
  }

  static String _textureName(_Metrics m) {
    if (m.edge > .3) return 'very textured';
    if (m.edge > .17) return 'a little crumbly-looking';
    if (m.edge < .05) return 'smooth and glossy';
    if (m.brightness > .65) return 'bright and soft-looking';
    return 'pleasantly lumpy';
  }

  static String _scentFor(FoodCategory category) {
    switch (category) {
      case FoodCategory.fruit:
      case FoodCategory.berry:
      case FoodCategory.citrus:
        return 'sweet, sunny, and a little bit tart';
      case FoodCategory.veggie:
      case FoodCategory.leafy:
        return 'green and dewy, like a tiny garden';
      case FoodCategory.dessert:
        return 'sugar, vanilla, and excellent decisions';
      case FoodCategory.bakery:
        return 'warm bread and toasted edges';
      case FoodCategory.savory:
        return 'savoury and rich, with a little steam';
      case FoodCategory.fried:
        return 'crispy, salty, dangerously snackable';
      case FoodCategory.drink:
        return 'cool, sip-able, and slightly mysterious';
      case FoodCategory.snack:
        return 'salt and crunch, my favourite sound';
      case FoodCategory.spicy:
        return 'spicy enough to make my goo stand up';
      case FoodCategory.inedible:
        return 'dust, pixels, and absolutely no snacks';
      case FoodCategory.mystery:
        return 'something… new. My goo is intrigued.';
    }
  }

  static String _tasteWord(FoodTaste taste) {
    final top = taste.strongest.first;
    return '${top.key} ${top.value > .7 ? 'energy' : 'vibes'}';
  }

  static String _labelFor(FoodCategory category, String colorWord) {
    switch (category) {
      case FoodCategory.fruit:
        return 'a $colorWord something fruity';
      case FoodCategory.berry:
        return 'a little $colorWord berry-ish thing';
      case FoodCategory.citrus:
        return 'a bright citrusy thing';
      case FoodCategory.veggie:
        return 'a fresh green-ish snack';
      case FoodCategory.leafy:
        return 'a leafy little salad situation';
      case FoodCategory.dessert:
        return 'a sweet $colorWord treat';
      case FoodCategory.bakery:
        return 'a warm, bready thing';
      case FoodCategory.savory:
        return 'a savoury little meal';
      case FoodCategory.fried:
        return 'a crispy, golden snack';
      case FoodCategory.drink:
        return 'something drinkable';
      case FoodCategory.snack:
        return 'a crunchy little snack';
      case FoodCategory.spicy:
        return 'a spicy little situation';
      case FoodCategory.inedible:
        return 'a not-quite-food object';
      case FoodCategory.mystery:
        return 'a delicious mystery';
    }
  }

  static String _emojiFor(FoodCategory category, _Metrics m) {
    switch (category) {
      case FoodCategory.fruit:
        if (m.redRatio > .2) return '🍎';
        if (m.orangeRatio > .2) return '🍊';
        if (m.purpleRatio > .15) return '🍇';
        return '🍏';
      case FoodCategory.berry:
        return m.redRatio > .15 ? '🍓' : '🫐';
      case FoodCategory.citrus:
        return '🍋';
      case FoodCategory.veggie:
        return '🥦';
      case FoodCategory.leafy:
        return '🥗';
      case FoodCategory.dessert:
        return '🍰';
      case FoodCategory.bakery:
        return '🍞';
      case FoodCategory.savory:
        return '🍛';
      case FoodCategory.fried:
        return '🍟';
      case FoodCategory.drink:
        return '🥤';
      case FoodCategory.snack:
        return '🍿';
      case FoodCategory.spicy:
        return '🌶️';
      case FoodCategory.inedible:
        return '🪴';
      case FoodCategory.mystery:
        return '🫧';
    }
  }

  static String _noteFor(FoodCategory category, _Metrics m) {
    switch (category) {
      case FoodCategory.fruit:
      case FoodCategory.berry:
      case FoodCategory.citrus:
        return 'Fresh colours usually mean fresh snacks. Your goo approves.';
      case FoodCategory.veggie:
      case FoodCategory.leafy:
        return 'Green things make my goo feel sparkly and virtuous.';
      case FoodCategory.dessert:
        return 'A sometimes-snack. My goo has decided today is sometimes.';
      case FoodCategory.bakery:
      case FoodCategory.savory:
        return 'Warm, filling energy. Perfect for a long day of being a slime.';
      case FoodCategory.fried:
      case FoodCategory.snack:
        return 'Crunchy, salty, a little chaotic. My favourite kind of chaos.';
      case FoodCategory.drink:
        return 'Hydration! My goo is mostly vibes, but it still appreciates a sip.';
      case FoodCategory.spicy:
        return 'Spice detected. My goo may briefly leave my body.';
      case FoodCategory.inedible:
        return 'This does not read as food. I love you, but I am not eating your belongings.';
      case FoodCategory.mystery:
        return 'Mystery snack! Confidence is low, curiosity is very high.';
    }
  }

  /// Mochi's personal taste test.
  static FoodVerdict evaluate(FoodAnalysis food) {
    if (!food.edible) {
      return FoodVerdict(
        score: .04,
        title: 'NOT FOOD',
        line: 'I—that is not a snack! I am not putting a whole object in my goo. But I appreciate the trust.',
        emoji: '😳',
        mood: Mood.scared,
        particles: const ['❔', '💦'],
        sound: 'yuck',
        accepted: false,
      );
    }

    final t = food.taste;
    var score = .42;
    score += t.sweet * .20;
    score += t.sour * .05;
    score += t.salty * .08;
    score += t.umami * .12;
    score += t.fresh * .20;
    score += t.crunch * .09;
    score += t.filling * .06;
    score -= t.bitter * .17;
    score -= t.spicy * .22;

    switch (food.category) {
      case FoodCategory.fruit:
      case FoodCategory.berry:
      case FoodCategory.citrus:
        score += .10;
        break;
      case FoodCategory.dessert:
        score += .14;
        break;
      case FoodCategory.veggie:
        score += .03;
        break;
      case FoodCategory.leafy:
        score -= .02;
        break;
      case FoodCategory.spicy:
        score -= .06;
        break;
      default:
        break;
    }

    final jitter = ((food.label.hashCode % 120) - 60) / 1000.0;
    score = (score + jitter).clamp(0.0, 1.0).toDouble();

    if (t.spicy > .74) {
      return FoodVerdict(
        score: score * .7,
        title: 'SPICY!!',
        line: 'HOT. HOT. My goo is on fire—but in a weirdly proud way. *tiny steam noises*',
        emoji: '🥵',
        mood: Mood.dizzy,
        particles: const ['🔥', '💨', '💦'],
        sound: 'spicy',
        accepted: true,
      );
    }
    if (t.sour > .8) {
      return FoodVerdict(
        score: score * .8,
        title: 'SOUR!',
        line: 'My whole face just folded inward. That was a lemon-level betrayal. I kind of liked it?',
        emoji: '😖',
        mood: Mood.dizzy,
        particles: const ['🍋', '💦', '✨'],
        sound: 'sour',
        accepted: true,
      );
    }
    if (t.bitter > .55) {
      return FoodVerdict(
        score: score * .7,
        title: 'BITTER',
        line: 'Hmm. That is a very grown-up flavour. My goo is not old enough for this.',
        emoji: '😣',
        mood: Mood.sad,
        particles: const ['💧', '🍂'],
        sound: 'yuck',
        accepted: true,
      );
    }

    if (score >= .8) {
      return FoodVerdict(
        score: score,
        title: 'FAVOURITE',
        line: 'Okay. Okay. This is the best thing that has ever happened to my goo. Can I have another? Not now. Maybe now.',
        emoji: '😍',
        mood: Mood.loved,
        particles: const ['💖', '💕', '✨', '😋'],
        sound: 'sparkle',
        accepted: true,
      );
    }
    if (score >= .64) {
      return FoodVerdict(
        score: score,
        title: 'LOVED IT',
        line: 'Mmm! That hit the exact spot. My goo is doing a little happy wave.',
        emoji: '😋',
        mood: Mood.happy,
        particles: const ['💚', '✨', '😋'],
        sound: 'happy',
        accepted: true,
      );
    }
    if (score >= .48) {
      return FoodVerdict(
        score: score,
        title: 'LIKED IT',
        line: 'That was nice! Not life-changing, but my tummy is smiling. Which is a thing slimes can do.',
        emoji: '🙂',
        mood: Mood.happy,
        particles: const ['💚', '✨'],
        sound: 'munch',
        accepted: true,
      );
    }
    if (score >= .34) {
      return FoodVerdict(
        score: score,
        title: 'HMMMM',
        line: 'It is… food-adjacent. I will finish it out of respect for your effort.',
        emoji: '😐',
        mood: Mood.content,
        particles: const ['💭'],
        sound: 'munch',
        accepted: true,
      );
    }
    if (score >= .18) {
      return FoodVerdict(
        score: score,
        title: 'NOT MY THING',
        line: 'I am trying to be polite, but my goo is making a face without my permission.',
        emoji: '😣',
        mood: Mood.annoyed,
        particles: const ['💦', '🍂'],
        sound: 'yuck',
        accepted: true,
      );
    }
    return FoodVerdict(
      score: score,
      title: 'ABSOLUTELY NOT',
      line: 'Nope. Nope nope nope. My goo has filed a formal complaint. But thank you for the snack attempt.',
      emoji: '🤢',
      mood: Mood.sick,
      particles: const ['💦', '🥴', '🍂'],
      sound: 'yuck',
      accepted: true,
    );
  }
}

class _Metrics {
  final double brightness;
  final double saturation;
  final double edge;
  final double dominantHue;
  final double greenRatio;
  final double redRatio;
  final double orangeRatio;
  final double yellowRatio;
  final double blueRatio;
  final double purpleRatio;
  final double brownRatio;
  final double whiteRatio;
  final double darkRatio;
  final double brightRatio;
  final double hueConcentration;
  final double r;
  final double g;
  final double b;

  const _Metrics({
    required this.brightness,
    required this.saturation,
    required this.edge,
    required this.dominantHue,
    required this.greenRatio,
    required this.redRatio,
    required this.orangeRatio,
    required this.yellowRatio,
    required this.blueRatio,
    required this.purpleRatio,
    required this.brownRatio,
    required this.whiteRatio,
    required this.darkRatio,
    required this.brightRatio,
    required this.hueConcentration,
    required this.r,
    required this.g,
    required this.b,
  });
}
