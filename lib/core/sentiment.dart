import 'dart:math' as math;

class SentimentResult {
  final double score; // -1 (very heavy) .. 1 (very bright)
  final double intensity; // 0..1
  final bool crisis;
  final bool distressed;
  final Set<String> feelings;

  const SentimentResult({
    required this.score,
    required this.intensity,
    required this.crisis,
    required this.distressed,
    required this.feelings,
  });
}

/// A small, explainable sentiment reader. It is not a diagnosis; it simply
/// helps Mochi notice which kind of listening the moment needs.
class Sentiment {
  Sentiment._();

  static final RegExp _crisisPatterns = RegExp(
    r"(kill(ing)? myself|kill me|end(ing)? (my|this) life|want to die|wanna die|don'?t want to (be alive|live|exist)|do not want to (be alive|live|exist)|suicidal|suicide|self[- ]?harm|hurt(ing)? myself|cut(ting)? myself|better off dead|no reason to live|take my own life|overdose)",
    caseSensitive: false,
  );

  static const Map<String, double> _lexicon = {
    // heavy
    'sad': -.6,
    'unhappy': -.6,
    'down': -.4,
    'depressed': -.9,
    'depressing': -.8,
    'miserable': -.9,
    'heartbroken': -.9,
    'heartbreak': -.8,
    'crying': -.7,
    'cry': -.5,
    'tears': -.5, 'grief': -.8, 'grieving': -.8, 'loss': -.6, 'lost': -.4,
    'lonely': -.7, 'alone': -.5, 'isolated': -.7, 'empty': -.6, 'numb': -.6,
    'anxious': -.7,
    'anxiety': -.7,
    'panic': -.9,
    'panicking': -.9,
    'worried': -.5,
    'worry': -.5,
    'stress': -.6,
    'stressed': -.7,
    'overwhelmed': -.7,
    'overwhelming': -.6,
    'exhausted': -.6,
    'tired': -.4,
    'drained': -.6,
    'burnt': -.5,
    'burnout': -.7,
    'angry': -.6, 'mad': -.5, 'furious': -.8, 'annoyed': -.4, 'irritated': -.4,
    'hate': -.7,
    'disgusting': -.6,
    'awful': -.7,
    'terrible': -.7,
    'horrible': -.7,
    'bad': -.4, 'rough': -.4, 'hard': -.3, 'difficult': -.3, 'struggling': -.5,
    'afraid': -.6, 'scared': -.6, 'fear': -.5, 'terrified': -.8,
    'hurt': -.5, 'hurting': -.6, 'pain': -.6, 'painful': -.6, 'broken': -.7,
    'failure': -.7,
    'failed': -.6,
    'fail': -.5,
    'worthless': -.9,
    'useless': -.7,
    'stupid': -.5,
    'ugly': -.6,
    'hopeless': -.8,
    'helpless': -.7,
    'trapped': -.7,
    'guilty': -.5, 'shame': -.6, 'ashamed': -.6, 'embarrassed': -.4,
    'jealous': -.4, 'resentful': -.5, 'disappointed': -.5, 'disappointing': -.5,
    'sick': -.3, 'ache': -.4, 'aching': -.4,
    // light
    'happy': .7,
    'good': .4,
    'great': .7,
    'amazing': .8,
    'awesome': .8,
    'wonderful': .8,
    'lovely': .7,
    'love': .8,
    'loved': .8,
    'loving': .7,
    'joy': .8,
    'joyful': .8,
    'excited': .7, 'exciting': .6, 'proud': .7, 'grateful': .7, 'thankful': .7,
    'calm': .5,
    'peaceful': .6,
    'relaxed': .5,
    'safe': .5,
    'hopeful': .6,
    'hope': .4,
    'better': .4,
    'improved': .4,
    'healing': .5,
    'healed': .5,
    'okay': .1,
    'fine': .1,
    'fun': .6,
    'funny': .6,
    'laugh': .6,
    'laughing': .6,
    'smile': .5,
    'smiling': .5,
    'cute': .6, 'sweet': .5, 'kind': .5, 'warm': .4, 'cozy': .5, 'friend': .4,
    'win': .5, 'won': .5, 'success': .6, 'celebrate': .6,
    'sleepy': -.2, 'bored': -.3,
  };

  static const List<String> _intensifiers = [
    'very',
    'really',
    'so',
    'extremely',
    'super',
    'totally',
    'completely',
    'incredibly',
    'deeply',
    'kind of',
    'a bit',
    'slightly',
  ];
  static const List<String> _negators = [
    'not',
    'never',
    'no',
    'none',
    'nobody',
    'nothing',
    "don't",
    'dont',
    "doesn't",
    "didn't",
    "isn't",
    "wasn't",
    "can't",
    "cant",
    'cannot',
    'hardly',
    'barely',
  ];

  static SentimentResult analyze(String raw) {
    final text = raw.toLowerCase().trim();
    if (text.isEmpty) {
      return const SentimentResult(
        score: 0,
        intensity: 0,
        crisis: false,
        distressed: false,
        feelings: {},
      );
    }

    final crisis = _crisisPatterns.hasMatch(text);
    final words = text
        .replaceAll(RegExp(r"[^a-z0-9' ]"), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    var total = 0.0;
    var hits = 0;
    final feelings = <String>{};

    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      var value = _lexicon[word] ?? 0;
      if (value == 0) {
        // Light stemming for common endings.
        if (word.endsWith('ing') &&
            _lexicon.containsKey(word.substring(0, word.length - 3))) {
          value = _lexicon[word.substring(0, word.length - 3)]!;
        } else if (word.endsWith('ed') &&
            _lexicon.containsKey(word.substring(0, word.length - 2))) {
          value = _lexicon[word.substring(0, word.length - 2)]!;
        }
      }
      if (value == 0) continue;

      var multiplier = 1.0;
      for (var back = 1; back <= 2 && i - back >= 0; back++) {
        final prev = words[i - back];
        if (_intensifiers.contains(prev)) multiplier *= 1.45;
        if (_negators.contains(prev)) multiplier *= -.85;
      }
      total += value * multiplier;
      hits++;
      _tagFeelings(word, feelings);
    }

    // Emoji-ish cues that survive tokenisation.
    if (text.contains(':)') ||
        text.contains(':-)') ||
        text.contains('💚') ||
        text.contains('😊')) {
      total += .6;
      feelings.add('happy');
    }
    if (text.contains(':(') ||
        text.contains(':-(') ||
        text.contains('💔') ||
        text.contains('😭')) {
      total -= .6;
      feelings.add('sad');
    }

    final normalized = (total / math.max(1, hits)).clamp(-1.0, 1.0).toDouble();
    final intensity = (hits / 4.0).clamp(0.0, 1.0).toDouble();
    final distressed =
        crisis ||
        normalized < -.45 ||
        text.contains('panic') ||
        text.contains('overwhelmed');

    return SentimentResult(
      score: normalized,
      intensity: intensity,
      crisis: crisis,
      distressed: distressed,
      feelings: feelings,
    );
  }

  static void _tagFeelings(String word, Set<String> feelings) {
    if ([
      'sad',
      'depressed',
      'miserable',
      'cry',
      'crying',
      'tears',
      'heartbroken',
      'grief',
      'hopeless',
      'empty',
      'numb',
    ].contains(word)) {
      feelings.add('sad');
    }
    if ([
      'anxious',
      'anxiety',
      'panic',
      'worried',
      'worry',
      'afraid',
      'scared',
      'terrified',
      'nervous',
    ].contains(word)) {
      feelings.add('anxious');
    }
    if ([
      'angry',
      'mad',
      'furious',
      'annoyed',
      'irritated',
      'hate',
      'resentful',
    ].contains(word)) {
      feelings.add('angry');
    }
    if (['lonely', 'alone', 'isolated'].contains(word)) feelings.add('lonely');
    if ([
      'tired',
      'exhausted',
      'drained',
      'sleepy',
      'burnt',
      'burnout',
    ].contains(word)) {
      feelings.add('tired');
    }
    if ([
      'stress',
      'stressed',
      'overwhelmed',
      'overwhelming',
      'pressure',
    ].contains(word)) {
      feelings.add('stressed');
    }
    if ([
      'happy',
      'great',
      'amazing',
      'awesome',
      'excited',
      'proud',
      'grateful',
      'joy',
      'joyful',
      'love',
      'loved',
    ].contains(word)) {
      feelings.add('happy');
    }
  }
}
