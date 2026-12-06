import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'audio_service.dart';
import 'chat_brain.dart';
import 'food_analyzer.dart';
import 'llm_client.dart';
import 'models.dart';
import 'palette.dart';
import 'save_service.dart';
import 'sentiment.dart';
import 'speech_lines.dart';

/// The single source of truth for Mochi's little life.
class AppState extends ChangeNotifier {
  AppState();

  static late AppState instance;

  final Random _random = Random();
  final ChatBrain _brain = ChatBrain();

  late SlimeStats stats;
  late AppSettings settings;
  List<ChatMessage> messages = [];
  List<MealRecord> meals = [];

  bool ready = false;
  bool typing = false;
  bool sleeping = false;

  String? _speech;
  DateTime? _speechUntil;
  DateTime? _speechAt;
  Mood? _tempMood;
  DateTime? _tempMoodUntil;
  DateTime? _sulkUntil;

  Timer? _ticker;
  Timer? _speechTimer;
  Timer? _saveTimer;
  DateTime _lastTickSave = DateTime.now();
  DateTime _lastIdleCheck = DateTime.now();
  DateTime? _sleepStarted;

  String? get speech => _speech;
  bool get isSpeaking =>
      _speech != null &&
      _speechUntil != null &&
      DateTime.now().isBefore(_speechUntil!);

  String get userName => settings.userName.trim();
  String get displayUser => userName.isEmpty ? 'friend' : userName;
  String get slimeName =>
      stats.slimeName.trim().isEmpty ? 'Mochi' : stats.slimeName.trim();
  SlimeSkin get skin => SlimeSkin.byId(stats.skinId);

  Mood get mood {
    final now = DateTime.now();
    if (_tempMood != null &&
        _tempMoodUntil != null &&
        now.isBefore(_tempMoodUntil!)) {
      return _tempMood!;
    }
    if (sleeping) return Mood.sleepy;
    if (_sulkUntil != null && now.isBefore(_sulkUntil!)) return Mood.annoyed;
    if (stats.irritation >= 82) return Mood.angry;
    if (stats.irritation >= 52) return Mood.annoyed;
    if (stats.energy <= 14) return Mood.sleepy;
    if (stats.hunger >= 80) return Mood.hungry;
    if (stats.joy <= 20) return Mood.sad;
    if (stats.joy >= 88 && stats.bond >= 55) return Mood.excited;
    if (stats.joy >= 76) return Mood.happy;
    if (stats.bond >= 82) return Mood.loved;
    return Mood.content;
  }

  String get moodLabel {
    switch (mood) {
      case Mood.content:
        return 'cosy';
      case Mood.happy:
        return 'happy';
      case Mood.excited:
        return 'bouncy';
      case Mood.loved:
        return 'smitten';
      case Mood.curious:
        return 'curious';
      case Mood.annoyed:
        return 'huffy';
      case Mood.angry:
        return 'grumpy';
      case Mood.sad:
        return 'quiet';
      case Mood.scared:
        return 'startled';
      case Mood.sleepy:
        return 'sleepy';
      case Mood.hungry:
        return 'hungry';
      case Mood.dizzy:
        return 'wobbly';
      case Mood.sick:
        return 'queasy';
      case Mood.eating:
        return 'munching';
    }
  }

  Future<void> init() async {
    instance = this;
    await SaveService.instance.init();
    stats = SaveService.instance.loadStats() ?? SlimeStats.fresh();
    settings = SaveService.instance.loadSettings() ?? AppSettings();
    messages = SaveService.instance.loadChat();
    meals = SaveService.instance.loadMeals();

    _applyOfflineTime();

    Haptics.enabled = settings.hapticsOn;
    AudioService.instance.soundOn = settings.soundOn;
    AudioService.instance.musicOn = settings.musicOn;
    await AudioService.instance.init();
    if (settings.musicOn) {
      await AudioService.instance.startMusic();
    }

    ready = true;
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) => _tick());
    notifyListeners();
  }

  void _applyOfflineTime() {
    final now = DateTime.now();
    var minutes = now.difference(stats.lastSeen).inMinutes;
    if (minutes < 0) minutes = 0;
    final hours = (minutes / 60).clamp(0, 72).toDouble();

    if (minutes > 30 && settings.onboarded) {
      stats.hunger += hours * 5.2;
      stats.joy -= hours * 1.4;
      stats.energy += hours * 3.4;
      stats.irritation -= hours * 8;
      stats.energy = stats.energy.clamp(0, 100).toDouble();
      if (minutes > 600) {
        _speech = 'You were gone a while... I kept your spot warm. And I got a little hungry.';
        _speechUntil = now.add(const Duration(seconds: 7));
        _speechAt = now;
      }
    }

    final dayGap = DateTime(now.year, now.month, now.day)
        .difference(
          DateTime(
            stats.lastSeen.year,
            stats.lastSeen.month,
            stats.lastSeen.day,
          ),
        )
        .inDays;
    if (dayGap > 0) {
      stats.day += dayGap;
    }
    stats.lastSeen = now;
    stats.clamp();
  }

  FoodVerdict evaluateFood(FoodAnalysis food) => FoodAnalyzer.evaluate(food);

  void showSpeech(
    String text, {
    Duration duration = const Duration(seconds: 4),
  }) {
    _speech = text;
    _speechUntil = DateTime.now().add(duration);
    _speechAt = DateTime.now();
    _speechTimer?.cancel();
    _speechTimer = Timer(duration, () {
      if (_speech == text) {
        _speech = null;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void _setTempMood(Mood mood, Duration duration) {
    _tempMood = mood;
    _tempMoodUntil = DateTime.now().add(duration);
    notifyListeners();
  }

  Duration _speechLength(String text) {
    final seconds = (2.8 + text.length / 38).clamp(3.0, 8.5);
    return Duration(milliseconds: (seconds * 1000).round());
  }

  SlimeReaction react(String kind) {
    if (!ready) {
      return const SlimeReaction(text: '', particles: [], haptic: 'none');
    }

    final before = mood;
    final now = DateTime.now();
    final teasing =
        kind == 'poke' ||
        kind == 'tickle' ||
        kind == 'doubleTap' ||
        kind == 'shake' ||
        kind == 'drag';

    if (sleeping) {
      if (kind == 'rub' || kind == 'hold') {
        stats.energy += .6;
        stats.joy += .5;
        final text = SpeechLines.pick([
          'mmm… keep petting… I am asleep but I am listening…',
          'five more minutes… your hand is warm…',
          'zzz… soft…',
        ]);
        showSpeech(text, duration: const Duration(seconds: 3));
        _sound('purr');
        stats.clamp();
        saveSoon();
        return SlimeReaction(
          text: text,
          sound: 'purr',
          particles: const ['💤'],
          haptic: 'light',
        );
      }
      wake(quiet: true);
    }

    if (teasing &&
        (stats.irritation >= 82 ||
            (_sulkUntil != null && now.isBefore(_sulkUntil!)))) {
      stats.irritation += 2.5;
      stats.joy -= 1.2;
      stats.bond -= .15;
      _sulkUntil = now.add(const Duration(seconds: 25));
      _setTempMood(Mood.angry, const Duration(seconds: 5));
      final text = SpeechLines.pick([
        'I asked for a little space. I am going to sit here and be quiet for a minute.',
        'My goo is saying no. I am listening to it. I would like you to listen too.',
        'Not right now. I still like you. I just need my body back for a moment.',
      ]);
      showSpeech(text, duration: const Duration(seconds: 6));
      _sound('angry');
      _haptic('none');
      stats.clamp();
      saveSoon();
      return SlimeReaction(
        text: text,
        sound: 'angry',
        mood: Mood.angry,
        moodFor: const Duration(seconds: 5),
        particles: const ['💢', '💦'],
        haptic: 'none',
        boundary: true,
      );
    }

    SlimeReaction reaction;
    switch (kind) {
      case 'poke':
        stats.joy += .9;
        stats.bond += .15;
        stats.irritation += stats.irritation > 55 ? 4.2 : 3.0;
        stats.energy -= .15;
        reaction = SlimeReaction(
          text: SpeechLines.poke(before, displayUser),
          sound: 'boing',
          mood: before == Mood.sad ? Mood.sad : null,
          particles: const ['✨', '💧'],
          haptic: 'light',
        );
        break;
      case 'tickle':
        stats.joy += 2.1;
        stats.bond += .35;
        stats.irritation += 4.4;
        stats.energy -= .45;
        reaction = SlimeReaction(
          text: SpeechLines.tickle(before),
          sound: 'giggle',
          particles: const ['😂', '✨', '💚'],
          haptic: 'medium',
        );
        break;
      case 'rub':
        stats.joy += 1.6;
        stats.bond += .75;
        stats.irritation -= 6.5;
        stats.energy += .25;
        reaction = SlimeReaction(
          text: SpeechLines.rub(before, displayUser),
          sound: 'purr',
          particles: const ['💚', '✨'],
          haptic: 'light',
          mood: before == Mood.angry && stats.irritation < 60
              ? Mood.content
              : null,
        );
        break;
      case 'hold':
        stats.joy += 1.2;
        stats.bond += .9;
        stats.irritation -= 2;
        reaction = SlimeReaction(
          text: SpeechLines.hold(before),
          sound: 'purr',
          particles: const ['💗'],
          haptic: 'light',
        );
        break;
      case 'drag':
        stats.joy += 1.0;
        stats.bond += .25;
        stats.irritation += 1.5;
        stats.energy -= .2;
        reaction = SlimeReaction(
          text: SpeechLines.drag(),
          sound: 'squeak',
          particles: const ['💨', '✨'],
          haptic: 'light',
        );
        break;
      case 'doubleTap':
        stats.joy += 1.2;
        stats.irritation += 2.0;
        stats.energy -= .3;
        _setTempMood(Mood.scared, const Duration(milliseconds: 800));
        reaction = SlimeReaction(
          text: SpeechLines.doubleTap(),
          sound: 'squeak',
          mood: Mood.scared,
          moodFor: const Duration(milliseconds: 800),
          particles: const ['❗', '💦'],
          haptic: 'medium',
        );
        break;
      case 'shake':
        stats.joy -= .6;
        stats.irritation += 6.5;
        stats.energy -= 1;
        _setTempMood(Mood.dizzy, const Duration(seconds: 3));
        reaction = SlimeReaction(
          text: SpeechLines.shake(),
          sound: 'wobble',
          mood: Mood.dizzy,
          moodFor: const Duration(seconds: 3),
          particles: const ['💫', '🌀', '💦'],
          haptic: 'heavy',
        );
        break;
      default:
        return const SlimeReaction(text: '', particles: [], haptic: 'none');
    }

    if (before == Mood.hungry && (kind == 'poke' || kind == 'tickle')) {
      stats.joy -= .4;
    }

    stats.pets += kind == 'poke' || kind == 'rub' ? 1 : 0;
    stats.clamp();

    if (stats.irritation >= 82 && !teasing) {
      _sulkUntil = DateTime.now().add(const Duration(seconds: 25));
    }

    final text = reaction.text;
    if (text.isNotEmpty) showSpeech(text, duration: _speechLength(text));
    if (reaction.sound != null) _sound(reaction.sound!);
    _haptic(reaction.haptic);
    if (reaction.mood != null) _setTempMood(reaction.mood!, reaction.moodFor);
    saveSoon();
    notifyListeners();
    return reaction;
  }

  void _sound(String name) {
    AudioService.instance.play(name);
  }

  void _haptic(String strength) {
    Haptics.tap(strength);
  }

  void pet() {
    react('rub');
  }

  void clean() {
    if (!ready) return;
    stats.joy = (stats.joy + 5).clamp(0, 100).toDouble();
    stats.bond = (stats.bond + 2.2).clamp(0, 100).toDouble();
    stats.energy = (stats.energy + 2).clamp(0, 100).toDouble();
    final text = SpeechLines.pick([
      'Ohh, a bath! I am going to be the shiniest goo in the entire room.',
      'Scrub the corners! Not those corners. Those are my feelings.',
      'I am 20% water and 80% freshly polished. Look at me shine.',
    ]);
    showSpeech(text, duration: _speechLength(text));
    _setTempMood(Mood.happy, const Duration(seconds: 3));
    _sound('sparkle');
    _haptic('light');
    saveSoon();
    notifyListeners();
  }

  void sleep() {
    if (!ready) return;
    sleeping = true;
    _sleepStarted = DateTime.now();
    stats.joy = (stats.joy + 1).clamp(0, 100).toDouble();
    showSpeech(
      SpeechLines.pick([
        'Nap time. Wake me if you need me. Or if there is a snack. Mostly the snack.',
        'I am going to become a very soft puddle now. See you in a bit.',
        'Curling up… my goo is already halfway to dreamland…',
      ]),
      duration: const Duration(seconds: 4),
    );
    _setTempMood(Mood.sleepy, const Duration(seconds: 4));
    _sound('sleepy');
    saveSoon();
    notifyListeners();
  }

  void wake({bool quiet = false}) {
    if (!ready || !sleeping) return;
    final rested = _sleepStarted == null
        ? 0
        : DateTime.now().difference(_sleepStarted!).inMinutes;
    sleeping = false;
    _sleepStarted = null;
    stats.energy = (stats.energy + 8 + rested * 1.5).clamp(0, 100).toDouble();
    stats.joy = (stats.joy + 2).clamp(0, 100).toDouble();
    if (!quiet) {
      final text = SpeechLines.pick([
        'mm? I was having a good dream. You were there. And a sandwich.',
        'I am awake! Mostly. My left side is still asleep.',
        'Oh—hello. Did I miss anything? Besides you, I mean.',
      ]);
      showSpeech(text, duration: _speechLength(text));
      _setTempMood(Mood.curious, const Duration(seconds: 2));
    }
    _sound('squeak');
    saveSoon();
    notifyListeners();
  }

  void toggleSleep() => sleeping ? wake() : sleep();

  void rewardGame(int score) {
    if (!ready) return;
    final joyGain = (2 + score * .45).clamp(0.0, 12.0);
    stats.joy = (stats.joy + joyGain).clamp(0, 100).toDouble();
    stats.bond = (stats.bond + 1.4).clamp(0, 100).toDouble();
    stats.energy = (stats.energy - 2).clamp(0, 100).toDouble();
    final line = score >= 18
        ? 'That was incredible. My goo is still vibrating. You are a bubble legend.'
        : score >= 9
        ? 'That was fun! My goo got a little workout and my heart got a little fuller.'
        : 'We popped some bubbles. Low score, high vibes. I am proud of us.';
    showSpeech(line, duration: _speechLength(line));
    _setTempMood(
      score >= 9 ? Mood.excited : Mood.happy,
      const Duration(seconds: 3),
    );
    _sound('sparkle');
    saveSoon();
    notifyListeners();
  }

  void forgive() {
    stats.irritation = 0;
    _sulkUntil = null;
    stats.joy = (stats.joy + 3).clamp(0, 100).toDouble();
    stats.bond = (stats.bond + 2.5).clamp(0, 100).toDouble();
    final text = SpeechLines.forgiven();
    showSpeech(text, duration: _speechLength(text));
    _setTempMood(Mood.loved, const Duration(seconds: 3));
    _sound('sparkle');
    _haptic('medium');
    saveSoon();
    notifyListeners();
  }

  Future<FoodVerdict> feed({
    required FoodAnalysis food,
    required FoodVerdict verdict,
    required Uint8List photoBytes,
  }) async {
    if (!ready) return verdict;
    final beforeHunger = stats.hunger;

    if (!verdict.accepted) {
      stats.joy = (stats.joy - .8).clamp(0, 100).toDouble();
      stats.bond = (stats.bond + .3).clamp(0, 100).toDouble();
      _setTempMood(Mood.sick, const Duration(seconds: 2));
      showSpeech(verdict.line, duration: _speechLength(verdict.line));
      _sound('yuck');
      _haptic('light');
      saveSoon();
      notifyListeners();
      return verdict;
    }

    final fill = 12 + food.taste.filling * 36;
    stats.hunger = (stats.hunger - fill).clamp(0, 100).toDouble();
    final scoreDelta = (verdict.score - .42) * 9;
    stats.joy = (stats.joy + scoreDelta + 2).clamp(0, 100).toDouble();
    stats.bond = (stats.bond + 1.6).clamp(0, 100).toDouble();
    stats.energy = (stats.energy + 2).clamp(0, 100).toDouble();
    stats.meals += 1;
    _setTempMood(Mood.eating, const Duration(milliseconds: 1900));

    var finalLine = verdict.line;
    if (beforeHunger < 12) {
      finalLine = 'I was already full… but I ate it because it was from you. I am going to be a very round slime.';
      stats.joy = (stats.joy - 2).clamp(0, 100).toDouble();
    }
    showSpeech(finalLine, duration: _speechLength(finalLine));
    _sound(verdict.sound);
    _haptic('medium');
    stats.clamp();
    notifyListeners();
    saveSoon();

    final path = await SaveService.instance.saveMealPhoto(photoBytes);
    meals.add(
      MealRecord(
        photoPath: path,
        emoji: food.emoji,
        label: food.label,
        verdict: verdict.title,
        score: verdict.score,
        at: DateTime.now(),
      ),
    );
    await SaveService.instance.saveMeals(meals);
    notifyListeners();
    return verdict;
  }

  Future<ChatReply> sendChat(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) {
      return const ChatReply(text: '', action: ChatAction.none);
    }
    if (!ready) return const ChatReply(text: '', action: ChatAction.none);

    messages.add(ChatMessage(role: 'user', text: text, at: DateTime.now()));
    stats.chats += 1;
    stats.bond = (stats.bond + .15).clamp(0, 100).toDouble();
    typing = true;
    notifyListeners();
    saveSoon();

    final sentiment = Sentiment.analyze(text);
    final ctx = ChatContext(
      userName: settings.userName,
      slimeName: slimeName,
      stats: stats,
      history: List.unmodifiable(messages),
    );

    await Future<void>.delayed(
      Duration(milliseconds: 520 + _random.nextInt(620)),
    );

    String? cloudText;
    if (settings.aiReady && !sentiment.crisis) {
      cloudText = await LlmClient.reply(settings: settings, ctx: ctx);
    }

    ChatReply reply;
    if (cloudText != null && cloudText.isNotEmpty) {
      reply = ChatReply(
        text: cloudText,
        chips: const ['Tell me more', 'I had a rough day', 'Breathe with me'],
      );
    } else {
      reply = _brain.respond(text, ctx);
    }

    // A little emotional bookkeeping. Mochi stays steady, even when you are not.
    if (sentiment.score < -.55) {
      stats.joy = (stats.joy - .3).clamp(0, 100).toDouble();
    } else if (sentiment.score > .55) {
      stats.joy = (stats.joy + .7).clamp(0, 100).toDouble();
    }
    final lower = text.toLowerCase();
    if (lower.contains('sorry') || lower.contains('apolog')) {
      forgive();
    }
    if (RegExp(r"(you'?re|you are)\s+(stupid|ugly|annoying|dumb|the worst)")
            .hasMatch(lower) ||
        lower.contains('i hate you')) {
      stats.joy = (stats.joy - 2).clamp(0, 100).toDouble();
      stats.bond = (stats.bond - .4).clamp(0, 100).toDouble();
      stats.irritation = (stats.irritation + 4).clamp(0, 100).toDouble();
    }
    if (reply.action == ChatAction.sleep) {
      sleep();
    }

    messages.add(
      ChatMessage(
        role: 'slime',
        text: reply.text,
        at: DateTime.now(),
        crisis: reply.crisis,
      ),
    );
    typing = false;
    stats.clamp();
    saveSoon();
    notifyListeners();
    await SaveService.instance.saveChat(messages);
    return reply;
  }

  void setUserName(String value) {
    settings.userName = value.trim();
    saveSoon();
    notifyListeners();
  }

  void setSlimeName(String value) {
    final clean = value.trim();
    if (clean.isEmpty) return;
    stats.slimeName = clean;
    saveSoon();
    notifyListeners();
  }

  void completeOnboarding() {
    settings.onboarded = true;
    stats.lastSeen = DateTime.now();
    saveNow();
    notifyListeners();
  }

  void updateSettings({
    bool? soundOn,
    bool? musicOn,
    bool? hapticsOn,
    bool? cloudBrain,
    String? aiEndpoint,
    String? aiModel,
    String? aiKey,
  }) {
    if (soundOn != null) {
      settings.soundOn = soundOn;
      AudioService.instance.soundOn = soundOn;
      if (soundOn) _sound('sparkle');
    }
    if (musicOn != null) {
      settings.musicOn = musicOn;
      AudioService.instance.setMusicEnabled(musicOn);
    }
    if (hapticsOn != null) {
      settings.hapticsOn = hapticsOn;
      Haptics.enabled = hapticsOn;
    }
    if (cloudBrain != null) settings.cloudBrain = cloudBrain;
    if (aiEndpoint != null) settings.aiEndpoint = aiEndpoint.trim();
    if (aiModel != null) settings.aiModel = aiModel.trim();
    if (aiKey != null) settings.aiKey = aiKey.trim();
    saveSoon();
    notifyListeners();
  }

  bool skinUnlocked(SlimeSkin skin) => stats.bond >= skin.bondRequired;

  void setSkin(String id) {
    final skin = SlimeSkin.byId(id);
    if (!skinUnlocked(skin)) {
      final line =
          'I need a little more trust before I can wear ${skin.name}. Keep being soft with me?';
      showSpeech(line, duration: _speechLength(line));
      _sound('sad');
      notifyListeners();
      return;
    }
    stats.skinId = skin.id;
    final line = '${skin.name} Mochi reporting for squish duty. How do I look?';
    showSpeech(line, duration: _speechLength(line));
    _setTempMood(Mood.excited, const Duration(seconds: 3));
    _sound('sparkle');
    saveSoon();
    notifyListeners();
  }

  void _tick() {
    if (!ready) return;
    final now = DateTime.now();
    final previousSeen = stats.lastSeen;
    final minutes = now.difference(previousSeen).inMinutes.clamp(0, 60);
    stats.lastSeen = now;

    if (sleeping) {
      stats.energy = (stats.energy + 1.3).clamp(0, 100).toDouble();
      stats.hunger = (stats.hunger + .56).clamp(0, 100).toDouble();
      if (_sleepStarted != null &&
          now.difference(_sleepStarted!).inMinutes >= 8 &&
          stats.energy > 92) {
        sleeping = false;
        _sleepStarted = null;
        final text = SpeechLines.pick([
          'I woke up on my own. My goo feels brand new.',
          'That was a good nap. I dreamed I was a cloud with a snack.',
        ]);
        showSpeech(text, duration: _speechLength(text));
        _sound('squeak');
      }
    } else {
      stats.hunger = (stats.hunger + .035 + minutes * .0009)
          .clamp(0, 100)
          .toDouble();
      stats.joy = (stats.joy - .012 - minutes * .0002).clamp(0, 100).toDouble();
      stats.energy = (stats.energy - .012).clamp(0, 100).toDouble();
      if (now
              .difference(_speechAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .inSeconds >
          15) {
        stats.irritation = (stats.irritation - 1.4).clamp(0, 100).toDouble();
      }
    }

    if (_sulkUntil != null && now.isAfter(_sulkUntil!)) {
      _sulkUntil = null;
      stats.irritation = stats.irritation.clamp(0, 62).toDouble();
    }

    final dayGap = DateTime(now.year, now.month, now.day)
        .difference(
          DateTime(previousSeen.year, previousSeen.month, previousSeen.day),
        )
        .inDays;
    if (dayGap > 0) {
      stats.day += dayGap;
    }

    stats.clamp();

    if (!isSpeaking &&
        !typing &&
        !sleeping &&
        now.difference(_lastIdleCheck).inSeconds > 95) {
      _lastIdleCheck = now;
      final chance = stats.hunger > 72 || stats.joy < 30 ? .8 : .45;
      if (_random.nextDouble() < chance) {
        final text = SpeechLines.idle(mood, displayUser);
        showSpeech(text, duration: _speechLength(text));
      }
    }

    if (now.difference(_lastTickSave).inMinutes >= 2) {
      _lastTickSave = now;
      saveNow();
    }

    notifyListeners();
  }

  void saveSoon() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 650), saveNow);
  }

  Future<void> saveNow() async {
    if (!ready) return;
    stats.clamp();
    await SaveService.instance.saveStats(stats);
    await SaveService.instance.saveSettings(settings);
    await SaveService.instance.saveChat(messages);
    await SaveService.instance.saveMeals(meals);
  }

  Future<void> resetEverything() async {
    await SaveService.instance.clearAll();
    stats = SlimeStats.fresh();
    settings = AppSettings();
    messages = [];
    meals = [];
    _speech = null;
    _tempMood = null;
    sleeping = false;
    typing = false;
    _sulkUntil = null;
    Haptics.enabled = settings.hapticsOn;
    AudioService.instance.soundOn = settings.soundOn;
    AudioService.instance.musicOn = settings.musicOn;
    saveNow();
    notifyListeners();
  }

  Future<void> setMusicEnabled(bool enabled) async {
    await AudioService.instance.setMusicEnabled(enabled);
  }

  Future<void> pauseAudio() => AudioService.instance.pauseForLifecycle();
  Future<void> resumeAudio() => AudioService.instance.resumeForLifecycle();

  @override
  void dispose() {
    _ticker?.cancel();
    _speechTimer?.cancel();
    _saveTimer?.cancel();
    super.dispose();
  }
}
