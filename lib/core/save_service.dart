import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Local-first persistence. Everything Mochi remembers stays on this device.
class SaveService {
  SaveService._();

  static final SaveService instance = SaveService._();
  late SharedPreferences _prefs;

  static const _kStats = 'mochi.stats.v1';
  static const _kSettings = 'mochi.settings.v1';
  static const _kChat = 'mochi.chat.v1';
  static const _kMeals = 'mochi.meals.v1';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SlimeStats? loadStats() {
    final raw = _prefs.getString(_kStats);
    if (raw == null) return null;
    try {
      return SlimeStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveStats(SlimeStats stats) async {
    await _prefs.setString(_kStats, jsonEncode(stats.toJson()));
  }

  AppSettings? loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null) return null;
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  List<ChatMessage> loadChat() {
    final raw = _prefs.getString(_kChat);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveChat(List<ChatMessage> messages) async {
    final trimmed = messages.length > 160
        ? messages.sublist(messages.length - 160)
        : messages;
    await _prefs.setString(
      _kChat,
      jsonEncode(trimmed.map((m) => m.toJson()).toList()),
    );
  }

  List<MealRecord> loadMeals() {
    final raw = _prefs.getString(_kMeals);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(MealRecord.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMeals(List<MealRecord> meals) async {
    final trimmed = meals.length > 40
        ? meals.sublist(meals.length - 40)
        : meals;
    await _prefs.setString(
      _kMeals,
      jsonEncode(trimmed.map((m) => m.toJson()).toList()),
    );
  }

  Future<String?> saveMealPhoto(Uint8List bytes) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final snackbook = Directory(
        '${dir.path}${Platform.pathSeparator}snackbook',
      );
      if (!await snackbook.exists()) {
        await snackbook.create(recursive: true);
      }
      var data = bytes;
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        final resized = decoded.width > 1000
            ? img.copyResize(
                decoded,
                width: 1000,
                interpolation: img.Interpolation.average,
              )
            : decoded;
        data = Uint8List.fromList(img.encodeJpg(resized, quality: 84));
      }
      final file = File(
        '${snackbook.path}${Platform.pathSeparator}meal_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await file.writeAsBytes(data, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAll() async {
    await _prefs.remove(_kStats);
    await _prefs.remove(_kSettings);
    await _prefs.remove(_kChat);
    await _prefs.remove(_kMeals);
    try {
      final dir = await getApplicationSupportDirectory();
      final snackbook = Directory(
        '${dir.path}${Platform.pathSeparator}snackbook',
      );
      if (await snackbook.exists()) {
        await snackbook.delete(recursive: true);
      }
    } catch (_) {
      // Photos can be cleaned up manually if the OS has them locked.
    }
  }
}
