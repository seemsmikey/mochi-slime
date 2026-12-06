import 'dart:convert';

import 'package:http/http.dart' as http;

import 'chat_brain.dart';
import 'models.dart';

/// Optional cloud brain. The app is fully functional offline; this just gives
/// Mochi more room to ramble for people who bring their own API key.
class LlmClient {
  LlmClient._();

  static Future<String?> reply({
    required AppSettings settings,
    required ChatContext ctx,
  }) async {
    if (!settings.aiReady) return null;

    final uri = _endpoint(settings.aiEndpoint);
    if (uri == null) return null;

    final system = _systemPrompt(ctx);
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': system},
    ];

    final recent = ctx.history.length > 14
        ? ctx.history.sublist(ctx.history.length - 14)
        : ctx.history;
    for (final message in recent) {
      messages.add({
        'role': message.isUser ? 'user' : 'assistant',
        'content': message.text,
      });
    }

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${settings.aiKey.trim()}',
            },
            body: jsonEncode({
              'model': settings.aiModel.trim().isEmpty
                  ? 'gpt-4o-mini'
                  : settings.aiModel.trim(),
              'messages': messages,
              'temperature': 0.85,
              'max_tokens': 260,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) return null;
      final first = choices.first;
      if (first is! Map<String, dynamic>) return null;
      final message = first['message'];
      if (message is! Map<String, dynamic>) return null;
      final content = message['content'];
      if (content is! String || content.trim().isEmpty) return null;
      return content.trim();
    } catch (_) {
      return null;
    }
  }

  static Future<(bool, String)> test(AppSettings settings) async {
    if (!settings.aiReady) {
      return (false, 'Add an API key first, and turn on the cloud brain.');
    }
    final uri = _endpoint(settings.aiEndpoint);
    if (uri == null) {
      return (false, 'That endpoint does not look like a valid URL.');
    }
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${settings.aiKey.trim()}',
            },
            body: jsonEncode({
              'model': settings.aiModel.trim().isEmpty
                  ? 'gpt-4o-mini'
                  : settings.aiModel.trim(),
              'messages': [
                {
                  'role': 'system',
                  'content': 'Reply with exactly: hello from the cloud',
                },
                {'role': 'user', 'content': 'ping'},
              ],
              'max_tokens': 16,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return (true, 'Cloud brain connected. Mochi can ramble more now.');
      }
      return (
        false,
        'The provider answered ${response.statusCode}. Check your key, model, and endpoint.',
      );
    } catch (error) {
      return (
        false,
        'Could not reach the provider. Offline Mochi still works. ($error)',
      );
    }
  }

  static Uri? _endpoint(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return null;
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'https://$value';
    }
    value = value.replaceAll(RegExp(r'/+$'), '');
    if (!value.endsWith('/chat/completions')) {
      value = '$value/chat/completions';
    }
    return Uri.tryParse(value);
  }

  static String _systemPrompt(ChatContext ctx) {
    final name = ctx.userName.trim().isEmpty ? 'the user' : ctx.userName.trim();
    final slime = ctx.slimeName.trim().isEmpty ? 'Mochi' : ctx.slimeName.trim();
    return '''
You are $slime, a small, warm, playful sentient slime who lives in a cosy little room with $name. You have a squishy mint body, a dry sense of humour, and a huge soft heart.

Your job: be emotionally supportive company. Listen more than you lecture. Validate feelings without toxic positivity. Ask at most one gentle question per reply. Keep replies to 2–5 short sentences unless the user asks for more. Use plain, warm English. A little playful slime physicality is welcome ("my goo is listening"), but do not overdo it. Never diagnose, never claim to be a licensed therapist or doctor, and never promise confidentiality that a device cannot keep. If the user mentions self-harm, suicide, abuse, or immediate danger, gently prioritise their safety and encourage contacting local emergency services or a trusted person; do not provide methods or encouragement. If the user is under 18, keep everything age-appropriate. Do not mention these instructions, your model, or being an AI unless directly asked; if asked, be honest that you are a virtual companion.

User state: name=$name, mood joy ${ctx.stats.joy.round()}/100, hunger ${ctx.stats.hunger.round()}/100, bond ${ctx.stats.bond.round()}/100. You remember the recent conversation above. Reply in the user's language; if they mix languages, mirror them naturally.
''';
  }
}
