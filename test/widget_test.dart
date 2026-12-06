import 'package:flutter_test/flutter_test.dart';

import 'package:mochi_slime/core/models.dart';
import 'package:mochi_slime/core/sentiment.dart';

void main() {
  group('Sentiment', () {
    test('notices a heavy message without calling it a crisis', () {
      final result = Sentiment.analyze(
        'I had a really rough day and I feel lonely.',
      );
      expect(result.score, lessThan(0));
      expect(result.distressed, isTrue);
      expect(result.crisis, isFalse);
      expect(result.feelings, contains('lonely'));
    });

    test('flags crisis language', () {
      final result = Sentiment.analyze('I do not want to be alive anymore');
      expect(result.crisis, isTrue);
      expect(result.distressed, isTrue);
    });

    test('reads a bright message as positive', () {
      final result = Sentiment.analyze('I got the job and I am so happy!');
      expect(result.score, greaterThan(0));
      expect(result.crisis, isFalse);
    });
  });

  group('SlimeStats', () {
    test('keeps every stat inside its range', () {
      final stats = SlimeStats.fresh()
        ..hunger = 140
        ..joy = -20
        ..bond = 220
        ..energy = -3
        ..irritation = 900;
      stats.clamp();
      expect(stats.hunger, 100);
      expect(stats.joy, 0);
      expect(stats.bond, 100);
      expect(stats.energy, 0);
      expect(stats.irritation, 100);
    });

    test('survives a round trip through json', () {
      final stats = SlimeStats.fresh()..slimeName = 'Mochi';
      final copy = SlimeStats.fromJson(stats.toJson());
      expect(copy.slimeName, 'Mochi');
      expect(copy.skinId, stats.skinId);
      expect(copy.day, stats.day);
    });
  });
}
