import 'dart:math' as math;

enum Mood {
  content,
  happy,
  excited,
  loved,
  curious,
  annoyed,
  angry,
  sad,
  scared,
  sleepy,
  hungry,
  dizzy,
  sick,
  eating,
}

enum ChatAction { none, openFeed, openPlay, sleep, settings, home, breathing }

class SlimeStats {
  double hunger; // 0 = full, 100 = very hungry
  double joy; // 0..100
  double bond; // 0..100
  double energy; // 0..100
  double irritation; // 0..100, cools down over time
  int day;
  int meals;
  int pets;
  int chats;
  DateTime lastSeen;
  String slimeName;
  String skinId;

  SlimeStats({
    this.hunger = 34,
    this.joy = 68,
    this.bond = 24,
    this.energy = 82,
    this.irritation = 0,
    this.day = 1,
    this.meals = 0,
    this.pets = 0,
    this.chats = 0,
    required this.lastSeen,
    this.slimeName = 'Mochi',
    this.skinId = 'mint',
  });

  factory SlimeStats.fresh() => SlimeStats(lastSeen: DateTime.now());

  factory SlimeStats.fromJson(Map<String, dynamic> json) {
    double d(String key, double fallback) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? fallback;
      return fallback;
    }

    int i(String key, int fallback) {
      final value = json[key];
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    return SlimeStats(
      hunger: d('hunger', 34),
      joy: d('joy', 68),
      bond: d('bond', 24),
      energy: d('energy', 82),
      irritation: d('irritation', 0),
      day: i('day', 1),
      meals: i('meals', 0),
      pets: i('pets', 0),
      chats: i('chats', 0),
      lastSeen:
          DateTime.tryParse(json['lastSeen'] as String? ?? '') ??
          DateTime.now(),
      slimeName: json['slimeName'] as String? ?? 'Mochi',
      skinId: json['skinId'] as String? ?? 'mint',
    );
  }

  Map<String, dynamic> toJson() => {
    'hunger': hunger,
    'joy': joy,
    'bond': bond,
    'energy': energy,
    'irritation': irritation,
    'day': day,
    'meals': meals,
    'pets': pets,
    'chats': chats,
    'lastSeen': lastSeen.toIso8601String(),
    'slimeName': slimeName,
    'skinId': skinId,
  };

  void clamp() {
    hunger = hunger.clamp(0, 100).toDouble();
    joy = joy.clamp(0, 100).toDouble();
    bond = bond.clamp(0, 100).toDouble();
    energy = energy.clamp(0, 100).toDouble();
    irritation = irritation.clamp(0, 100).toDouble();
  }
}

class AppSettings {
  String userName;
  bool onboarded;
  bool soundOn;
  bool musicOn;
  bool hapticsOn;
  bool cloudBrain;
  String aiEndpoint;
  String aiModel;
  String aiKey;

  AppSettings({
    this.userName = '',
    this.onboarded = false,
    this.soundOn = true,
    this.musicOn = true,
    this.hapticsOn = true,
    this.cloudBrain = false,
    this.aiEndpoint = 'https://api.openai.com/v1',
    this.aiModel = 'gpt-4o-mini',
    this.aiKey = '',
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    userName: json['userName'] as String? ?? '',
    onboarded: json['onboarded'] as bool? ?? false,
    soundOn: json['soundOn'] as bool? ?? true,
    musicOn: json['musicOn'] as bool? ?? true,
    hapticsOn: json['hapticsOn'] as bool? ?? true,
    cloudBrain: json['cloudBrain'] as bool? ?? false,
    aiEndpoint: json['aiEndpoint'] as String? ?? 'https://api.openai.com/v1',
    aiModel: json['aiModel'] as String? ?? 'gpt-4o-mini',
    aiKey: json['aiKey'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'userName': userName,
    'onboarded': onboarded,
    'soundOn': soundOn,
    'musicOn': musicOn,
    'hapticsOn': hapticsOn,
    'cloudBrain': cloudBrain,
    'aiEndpoint': aiEndpoint,
    'aiModel': aiModel,
    'aiKey': aiKey,
  };

  bool get aiReady =>
      cloudBrain && aiKey.trim().isNotEmpty && aiEndpoint.trim().isNotEmpty;
}

class ChatMessage {
  final String role; // 'user' or 'slime'
  final String text;
  final DateTime at;
  final bool crisis;

  const ChatMessage({
    required this.role,
    required this.text,
    required this.at,
    this.crisis = false,
  });

  bool get isUser => role == 'user';

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    role: json['role'] as String? ?? 'slime',
    text: json['text'] as String? ?? '',
    at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
    crisis: json['crisis'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'role': role,
    'text': text,
    'at': at.toIso8601String(),
    'crisis': crisis,
  };
}

class MealRecord {
  final String? photoPath;
  final String emoji;
  final String label;
  final String verdict;
  final double score;
  final DateTime at;

  const MealRecord({
    this.photoPath,
    required this.emoji,
    required this.label,
    required this.verdict,
    required this.score,
    required this.at,
  });

  factory MealRecord.fromJson(Map<String, dynamic> json) => MealRecord(
    photoPath: json['photoPath'] as String?,
    emoji: json['emoji'] as String? ?? '🍽️',
    label: json['label'] as String? ?? 'a mystery snack',
    verdict: json['verdict'] as String? ?? 'okay',
    score: (json['score'] as num? ?? 0.5).toDouble(),
    at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'photoPath': photoPath,
    'emoji': emoji,
    'label': label,
    'verdict': verdict,
    'score': score,
    'at': at.toIso8601String(),
  };
}

class SlimeReaction {
  final String text;
  final String? sound;
  final Mood? mood;
  final Duration moodFor;
  final List<String> particles;
  final String haptic; // none, light, medium, heavy, vibrate
  final bool boundary;

  const SlimeReaction({
    required this.text,
    this.sound,
    this.mood,
    this.moodFor = const Duration(seconds: 2),
    this.particles = const [],
    this.haptic = 'none',
    this.boundary = false,
  });
}

double clamp01(double value) => value.clamp(0.0, 1.0).toDouble();

double lerp(double a, double b, double t) => a + (b - a) * t;

double easeOutCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();

double easeInOutCubic(double t) {
  if (t < 0.5) return 4 * t * t * t;
  return 1 - math.pow(-2 * t + 2, 3).toDouble() / 2;
}
