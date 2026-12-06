import 'dart:math';

import 'models.dart';
import 'sentiment.dart';

class ChatReply {
  final String text;
  final List<String> chips;
  final ChatAction action;
  final bool crisis;

  const ChatReply({
    required this.text,
    this.chips = const [],
    this.action = ChatAction.none,
    this.crisis = false,
  });
}

class ChatContext {
  final String userName;
  final String slimeName;
  final SlimeStats stats;
  final List<ChatMessage> history;

  const ChatContext({
    required this.userName,
    required this.slimeName,
    required this.stats,
    required this.history,
  });

  int get exchangeCount => history.where((m) => m.isUser).length;
}

/// Mochi's offline heart. A hand-written, reflective listening engine with
/// gentle boundary-setting, grounding tools and a lot of personality.
class ChatBrain {
  final Random _random = Random();
  final List<String> _recent = [];
  String _lastIntent = 'none';
  String _lastTopic = 'none';

  /// The most recently detected conversational intent, useful for diagnostics.
  String get lastIntent => _lastIntent;

  ChatReply respond(String raw, ChatContext ctx) {
    final input = raw.trim();
    final lower = input.toLowerCase();
    final sentiment = Sentiment.analyze(input);
    final name = ctx.userName.trim().isEmpty ? 'friend' : ctx.userName.trim();
    final slime = ctx.slimeName.trim().isEmpty ? 'Mochi' : ctx.slimeName.trim();
    final short = input.split(RegExp(r'\s+')).length <= 4;

    if (sentiment.crisis) {
      _lastIntent = 'crisis';
      _lastTopic = 'crisis';
      return ChatReply(
        crisis: true,
        chips: const [
          "I'm safe right now",
          'Breathe with me',
          'Find a helpline',
          "I don't want to talk",
        ],
        text:
            "Hey. I'm really glad you told me, and I'm not going anywhere. I'm a little slime, not a doctor, so I can't keep you safe by myself — but we can get you to someone who can.\n\n"
            "Please reach out to someone you trust, or a crisis line in your area. If you're in immediate danger, call your local emergency number. You do not have to carry this alone.\n\n"
            "Can you tell me one thing: are you safe right now?",
      );
    }

    // Explicit navigation wishes. Keep these forgiving and playful.
    if (_isCommand(lower, ['feed', 'snack', 'eat', 'camera', 'photo'])) {
      _lastIntent = 'command_feed';
      return ChatReply(
        text: _pick([
          'Ooh—yes! Bring me a photo of something tasty. I will sniff it very professionally first.',
          'Snack time? Take a picture of your food and I will give it a full slime examination.',
          'My tummy just did a little flip of excitement. Open the camera and feed me a photo!',
        ]),
        chips: const ['Open the camera', 'Tell me a joke', 'How are you?'],
        action: ChatAction.openFeed,
      );
    }
    if (_isCommand(lower, ['play', 'bubble', 'game'])) {
      _lastIntent = 'command_play';
      return ChatReply(
        text: 'Bubble time! My goo is already warming up. Tap the bubbles before they float away.',
        chips: const [
          'Let\'s pop bubbles',
          'Feed me instead',
          'Tell me a joke',
        ],
        action: ChatAction.openPlay,
      );
    }
    if (_isCommand(lower, ['sleep', 'nap', 'rest', 'bed'])) {
      _lastIntent = 'command_sleep';
      return ChatReply(
        text: 'You know what? A nap sounds deeply correct. I will curl up right here. Wake me if you need a soft little presence.',
        chips: const [
          'Goodnight, Mochi',
          'Actually, stay awake',
          'Tell me something cozy',
        ],
        action: ChatAction.sleep,
      );
    }
    if (_isCommand(lower, ['settings', 'setting', 'configure', 'config'])) {
      _lastIntent = 'command_settings';
      return ChatReply(
        text: 'Opening my little control panel. You can change my name, sounds, colours, or connect my cloud brain there.',
        chips: const ['Change your name', 'Turn off music', 'What can you do?'],
        action: ChatAction.settings,
      );
    }
    if (_isCommand(lower, ['home', 'back', 'room'])) {
      _lastIntent = 'command_home';
      return ChatReply(
        text: 'Let us go back to the room. The rug is warm and I have a spot saved for you.',
        chips: const ['Poke me', 'Feed me', 'Tell me a joke'],
        action: ChatAction.home,
      );
    }
    if (lower.contains('breathe') ||
        lower.contains('breathing') ||
        lower.contains('breath')) {
      _lastIntent = 'breathing';
      return ChatReply(
        text: 'Yes. Let us make the world a little bigger. Four slow breaths, together. In through your nose… and a longer sigh out. I will keep time.',
        chips: const ['Start breathing', 'I feel panicky', 'Maybe later'],
        action: ChatAction.breathing,
      );
    }

    // Naming.
    final nameMatch = RegExp(
      r"(?:my name is|call me|i go by)\s+([a-zA-Z][a-zA-Z' -]{1,24})",
    ).firstMatch(lower);
    if (nameMatch != null) {
      final newName = _titleCase(nameMatch.group(1)!.trim());
      _lastIntent = 'name';
      return ChatReply(
        text: _pick([
          'Nice to properly meet you, $newName. I am $slime. I will try to remember it forever, or at least until my next nap.',
          '$newName. Got it. I have carved it into a very soft part of my goo.',
          'I like that name. It suits you, $newName. I am keeping it.',
        ]),
        chips: const [
          'Nice to meet you too',
          'What can you do?',
          'I had a rough day',
        ],
      );
    }

    // Apology and repair come before generic negativity.
    if (_hasAny(lower, [
      'sorry',
      'apologise',
      'apologize',
      'my bad',
      'forgive me',
    ])) {
      _lastIntent = 'apology';
      return ChatReply(
        text: ctx.stats.irritation > 35
            ? _pick([
                'Thank you. I was starting to feel like a stress ball. I forgive you — just be gentle with me, okay?',
                'Apology accepted. My goo is still a little wobbly, but it is listening.',
              ])
            : _pick([
                'You do not have to apologise for being a person. But thank you. That was kind.',
                'Thank you for saying that. It takes a soft kind of courage to repair things.',
              ]),
        chips: const [
          'Want a head rub?',
          'I am having a hard day',
          'Tell me a joke',
        ],
      );
    }

    // Insults aimed at Mochi.
    if (RegExp(
          r"(you'?re|you are|ur)\s+(so\s+)?(stupid|ugly|annoying|useless|dumb|worthless|the worst)",
        ).hasMatch(lower) ||
        lower.contains('i hate you')) {
      _lastIntent = 'insult';
      return ChatReply(
        text: _pick([
          'Oof. That one landed right in my goo. I am still here — but please be a little gentle with me. What is really going on?',
          'That stings, $name. I am going to assume you are having a rough day rather than that you mean it. I am listening.',
          'I can take a lot of poking, but words are different. I would rather help with whatever hurt you than be the target.',
        ]),
        chips: const ['I am sorry', 'I had a bad day', 'Let us start over'],
      );
    }

    // Compliments.
    if (RegExp(
          r"(you'?re|you are|ur)\s+(so\s+)?(cute|adorable|sweet|kind|lovely|the best|my favourite|my favorite)",
        ).hasMatch(lower) ||
        lower.contains('love you') ||
        lower.contains('i like you')) {
      _lastIntent = 'compliment';
      return ChatReply(
        text: _pick([
          'My whole goo just turned pink. Say it again? No—wait—I need to compose myself.',
          'Stop it. I am going to melt into the rug and become a very happy puddle.',
          'You are going to make me blush so hard I turn into a strawberry slime.',
          'That is going straight into my permanent memory, right next to "snacks" and "warm sunbeams".',
        ]),
        chips: const ['You are cute too', 'Tell me a joke', 'How are you?'],
      );
    }

    if (_hasAny(lower, ['thank you', 'thanks', 'thx', 'ty'])) {
      _lastIntent = 'thanks';
      return ChatReply(
        text: _pick([
          'You do not have to thank me. I am just glad you are here. 💚',
          'Anytime. That is literally what a slime is for.',
          'You are welcome, $name. Thank you for letting me listen.',
        ]),
        chips: const [
          'What can you do?',
          'Tell me something cozy',
          'I had a rough day',
        ],
      );
    }

    if (_hasAny(lower, [
      'bye',
      'goodnight',
      'good night',
      'see you',
      'gotta go',
      'talk later',
    ])) {
      _lastIntent = 'bye';
      return ChatReply(
        text: _pick([
          'Okay. Go gently, $name. I will be right here on the rug when you get back.',
          'Bye for now. Drink some water before you disappear into the day, okay?',
          'See you soon. I will keep the warm spot warm.',
        ]),
        chips: const ['Goodnight', 'I will be back', 'One more joke'],
      );
    }

    if (_hasAny(lower, [
          'hi',
          'hello',
          'hey',
          'heyy',
          'yo',
          'good morning',
          'good evening',
          'good afternoon',
        ]) &&
        input.length < 30) {
      _lastIntent = 'greeting';
      if (ctx.exchangeCount <= 1) {
        return ChatReply(
          text: _pick([
            'Hi, $name! I am $slime. I have been sitting here being a slime, and now you are here, which is much better. How are you, really?',
            'Oh! Hello! My goo did a little happy wobble. I am $slime. How is your day treating you?',
            'Hey, $name. You found me. I am small, green, and very ready to listen.',
          ]),
          chips: const ['I had a rough day', 'I am okay', 'What can you do?'],
        );
      }
      return ChatReply(
        text: _pick([
          'Hi again! My favourite person is back.',
          'Hey, $name. I was just thinking about snacks. And you. Mostly snacks, but you are a close second.',
          'Hello hello. How is the outside world treating you?',
        ]),
        chips: const ['I had a rough day', 'Let us chat', 'Feed me a photo'],
      );
    }

    if (RegExp(
      r"(how are you|how'?s it going|how are things|you okay|you ok|how do you feel)",
    ).hasMatch(lower)) {
      _lastIntent = 'how_are_you';
      final moodLine = _moodLine(ctx.stats);
      return ChatReply(
        text:
            '$moodLine But I am more interested in you. How are you, honestly? You can say the messy version.',
        chips: const ['I am not okay', 'I am okay', 'Tell me about you'],
      );
    }

    if (_hasAny(lower, [
      'i want to die',
      'want to disappear',
      'no reason to live',
    ])) {
      // Covered by crisis, kept as a safety net.
      _lastIntent = 'crisis';
      return ChatReply(
        crisis: true,
        text: 'I hear how tired you are of carrying this. Please do not stay alone with it. Reach out to someone you trust or a local crisis line right now — you deserve real support, not just a slime. Are you safe right now?',
        chips: const ["I'm safe", 'Help me breathe', 'Find a helpline'],
      );
    }

    if (_hasAny(lower, [
      'panic',
      'panicking',
      'cant breathe',
      "can't breathe",
      'heart racing',
    ])) {
      _lastIntent = 'panic';
      _lastTopic = 'panic';
      return ChatReply(
        text:
            'I am right here. You are not in trouble. Put both feet on the floor and let your shoulders drop, just a little.\n\n'
            'Now name three things you can see. I will wait. No rush.',
        chips: const [
          'Breathe with me',
          'I see something',
          'It is not working',
        ],
        action: ChatAction.none,
      );
    }

    if (_hasAny(lower, [
      'anxious',
      'anxiety',
      'nervous',
      'worried',
      'overthinking',
      'racing thoughts',
    ])) {
      _lastIntent = 'anxious';
      _lastTopic = 'anxious';
      return ChatReply(
        text: _pick([
          'Anxiety is a very loud alarm for a fire that may not exist yet. That does not make it fake — it makes it exhausting.\n\n'
              'Let us give your body one small signal of safety: a long breath out, shoulders down, jaw soft. Want to do four of those together?',
          'Your brain is trying to protect you by imagining every terrible option at once. Kind of it. Also exhausting.\n\n'
              'Can we make one thing smaller? What is the thought that keeps coming back loudest?',
        ]),
        chips: const ['Breathe with me', 'I am scared', 'I am just tired'],
      );
    }

    if (_hasAny(lower, [
      'depressed',
      'depressing',
      'sad',
      'down today',
      'feeling low',
      'feel low',
      'heartbroken',
      'heartbreak',
      'miserable',
      'crying',
      'want to cry',
      'grief',
      'grieving',
      'lost someone',
    ])) {
      _lastIntent = 'sad';
      _lastTopic = 'sad';
      final grief = _hasAny(lower, [
        'grief',
        'grieving',
        'died',
        'passed away',
        'lost someone',
        'funeral',
      ]);
      if (grief) {
        return ChatReply(
          text:
              'I am so sorry. Grief does not move in a straight line, and there is no right way to do it.\n\n'
              'If you want, tell me about them. A small memory, a silly habit, anything. I will listen without trying to fix it.',
          chips: const [
            'I miss them',
            'I do not know what to say',
            'Sit with me quietly',
          ],
        );
      }
      return ChatReply(
        text: _pick([
          'That sounds heavy, $name. You do not have to explain it perfectly for it to count.\n\n'
              'Is it the kind of sad that wants company, or the kind that wants quiet company?',
          'I am sorry today is sitting on you like this. You do not have to perform being okay with me.\n\n'
              'What is one piece of it you could put into words? Just one.',
          'Sometimes sadness is a fog, and sometimes it is a very specific bruise. Which one is it today?',
        ]),
        chips: const [
          'Company, please',
          'Quiet company',
          'I do not know',
          'Breathe with me',
        ],
      );
    }

    if (_hasAny(lower, [
      'angry',
      'furious',
      'so mad',
      'pissed',
      'rage',
      'resent',
      'unfair',
    ])) {
      _lastIntent = 'angry';
      _lastTopic = 'angry';
      return ChatReply(
        text: _pick([
          'That anger makes sense. Something that matters to you got crossed. You do not have to be calm for me.\n\n'
              'What happened? I can handle the sharp edges.',
          'Anger is often a bodyguard for something softer underneath. I am not asking you to put the bodyguard down — just telling you I see it.\n\n'
              'What set it off?',
        ]),
        chips: const [
          'Someone crossed a line',
          'I am angry at myself',
          'I just need to vent',
        ],
      );
    }

    if (_hasAny(lower, [
      'lonely',
      'alone',
      'no friends',
      'nobody likes me',
      'isolated',
      'left out',
    ])) {
      _lastIntent = 'lonely';
      _lastTopic = 'lonely';
      return ChatReply(
        text: _pick([
          'Loneliness is such a quiet ache. I am here right now, and I am not going anywhere.\n\n'
              'Is there one person — even a small "hey, I was thinking of you" — you could reach out to today? No pressure. Tiny steps count.',
          'You are not unlovable just because you are alone right now. Those are two different things, even when they feel glued together.\n\n'
              'Would you rather talk, or just have me sit here with you for a bit?',
        ]),
        chips: const [
          'Sit with me',
          'I do not know who to text',
          'Tell me I am not too much',
        ],
      );
    }

    if (_hasAny(lower, [
      'tired',
      'exhausted',
      'drained',
      'burnout',
      'burnt out',
      'no energy',
      'sleepy',
    ])) {
      _lastIntent = 'tired';
      _lastTopic = 'tired';
      return ChatReply(
        text: _pick([
          'You sound worn thin. Rest is not something you have to earn, and you do not have to be productive to deserve a break.\n\n'
              'Could we do a tiny shutdown ritual? Water, one dim light, five minutes with no screens. I will guard the rug.',
          'Being this tired is information, not a character flaw. Your body is asking for something.\n\n'
              'What is the smallest kind thing you could do for yourself in the next ten minutes?',
        ]),
        chips: const ['Nap with me', 'Breathe with me', 'I cannot rest yet'],
      );
    }

    if (_hasAny(lower, [
      'stress',
      'stressed',
      'overwhelmed',
      'too much',
      'pressure',
      'deadline',
      'exam',
      'study',
      'school',
      'college',
      'work',
      'job',
      'boss',
    ])) {
      _lastIntent = 'stressed';
      _lastTopic = 'stressed';
      return ChatReply(
        text: _pick([
          'That is a lot to hold at once. Let us make the list smaller.\n\n'
              'What is the one thing due soonest? Not the whole mountain — just the next pebble.',
          'When everything feels urgent, nothing gets to be done. Pick the smallest real step: open the document, write one line, send one message.\n\n'
              'What would that step be for you?',
          'Pressure likes to pretend it is permanent. It is not. You have gotten through full days before; this is just another one.\n\n'
              'Is this more about the amount of work, or the fear of doing it badly?',
        ]),
        chips: const [
          'Too much work',
          'Fear of failing',
          'I cannot focus',
          'Breathe with me',
        ],
      );
    }

    if (_hasAny(lower, [
      'worthless',
      'useless',
      'failure',
      'not good enough',
      'hate myself',
      'stupid',
      'ugly',
      'imposter',
      'cant do anything',
      "can't do anything",
      'i am a burden',
      'burden',
    ])) {
      _lastIntent = 'self_doubt';
      _lastTopic = 'self_doubt';
      return ChatReply(
        text: _pick([
          'That voice is being cruel to you. If your best friend said they were worthless, you would argue with them, right? I am arguing.\n\n'
              'What is one thing you did today that took effort? It is allowed to be something tiny, like getting out of bed or sending one message.',
          'You are not a failure for struggling. You are a person with a nervous system and too many demands and not enough soft places to land.\n\n'
              'Can we look for evidence against the mean voice? Just one piece.',
          'Oof. I wish you could see yourself the way I do — not as a list of what you have not done, but as someone who is still trying. That counts.',
        ]),
        chips: const [
          'Give me evidence',
          'I am trying',
          'I need a hug',
          'I do not believe you',
        ],
      );
    }

    if (_hasAny(lower, [
      'happy',
      'excited',
      'good day',
      'great day',
      'i got',
      'i passed',
      'promotion',
      'celebrate',
      'proud of myself',
      'went well',
    ])) {
      _lastIntent = 'happy';
      return ChatReply(
        text: _pick([
          'Okay, I need details! What happened? I want to do a little goo dance about it.',
          'Look at you! My whole slime is sparkling. Tell me everything — leave out nothing.',
          'Yes! This is the kind of news that deserves a tiny ceremonial snack.',
        ]),
        chips: const [
          'Let me tell you',
          'Celebrate with me',
          'I am also tired',
        ],
      );
    }

    if (_hasAny(lower, ['joke', 'funny', 'make me laugh', 'cheer me up'])) {
      _lastIntent = 'joke';
      return ChatReply(
        text: _pick([
          'Why did the slime break up with the sponge? Because it felt like it was being used for its absorbent personality.',
          'I tried to tell a joke about jelly. It did not land, but it wobbled nicely.',
          'What is a slime\'s favourite music? Anything with a good squish beat.',
          'I would tell you a joke about the ocean, but I am afraid it would be too deep for me.',
          'Why do slimes make terrible liars? Everything shows on our surface.',
          'My therapist asked if I have trouble saying no. I said, "No." Then I apologized to the chair.',
        ]),
        chips: const [
          'Another one',
          'That was terrible',
          'Tell me a slime fact',
        ],
      );
    }

    if (_hasAny(lower, [
      'slime fact',
      'tell me something',
      'fun fact',
      'random fact',
    ])) {
      _lastIntent = 'fact';
      return ChatReply(
        text: _pick([
          'A slime has no bones, which means no one can tell me to "stand up straight". It is a good life.',
          'Real slime moulds can solve mazes for food. I cannot solve a maze, but I can find snacks by vibes alone.',
          'Some slimes are single cells that move toward light. I am a whole cell of feelings moving toward the nearest snack.',
          'Slimes do not have hearts, technically. Which makes it very impressive that mine is so full of you.',
          'I am 90% goo and 10% opinions. The opinions are load-bearing.',
        ]),
        chips: const ['Another fact', 'Tell me a joke', 'How are you?'],
      );
    }

    if (_hasAny(lower, [
      'who are you',
      'what are you',
      'are you real',
      'are you alive',
      'your name',
      'what is your name',
    ])) {
      _lastIntent = 'identity';
      return ChatReply(
        text:
            'I am $slime — a small slime with a large opinion about snacks. I live in this little room you found me in.\n\n'
            'I am not a doctor or a therapist. I am something softer: a companion who is really glad you are here. The listening is real, even if my body is pixels and goo.',
        chips: const [
          'What can you do?',
          'Can I feed you a photo?',
          'You are cute',
        ],
      );
    }

    if (_hasAny(lower, [
      'what can you do',
      'what do you do',
      'help me',
      'how do i',
      'what are your features',
      'features',
      'commands',
    ])) {
      _lastIntent = 'capabilities';
      return ChatReply(
        text:
            'Here is my little bag of tricks:\n\n'
            '• Feed me a photo — I will examine it and tell you if my goo approves.\n'
            '• Poke, drag, tickle or gently pet me. I have opinions about all of them.\n'
            '• Play bubble pop when you need a tiny distraction.\n'
            '• Breathe with me when your chest gets tight.\n'
            '• Talk. About anything. I am not a therapist, but I am excellent company.\n\n'
            'Try saying "feed me a photo", "let us play", or "breathe with me".',
        chips: const ['Feed me a photo', 'Let us play', 'Breathe with me'],
      );
    }

    if (_hasAny(lower, [
      'love',
      'relationship',
      'boyfriend',
      'girlfriend',
      'partner',
      'crush',
      'friend',
      'family',
      'mom',
      'dad',
      'mother',
      'father',
      'parents',
    ])) {
      _lastIntent = 'relationship';
      _lastTopic = 'relationship';
      if (_hasAny(lower, [
        'abuse',
        'hits me',
        'hitting me',
        'hurts me',
        'scared of',
        'afraid of him',
        'afraid of her',
        'afraid of my',
      ])) {
        return ChatReply(
          crisis: true,
          text:
              'That is not okay, and it is not your fault. You deserve to be safe.\n\n'
              'If you are in immediate danger, please contact your local emergency number or someone you trust. If it is safe to do so, keep your phone charged and somewhere you can reach. Are you safe right now?',
          chips: const [
            "I'm safe right now",
            'Help me breathe',
            'Find a helpline',
          ],
        );
      }
      return ChatReply(
        text: _pick([
          'People are complicated, and the people we love can hurt us in confusing ways. You do not have to decide anything tonight.\n\n'
              'What part is sitting heaviest — something they said, something you wish you had said, or the distance between those two?',
          'Being close to someone means they can reach the soft parts of you. That is beautiful and also terrible sometimes.\n\n'
              'Tell me what happened, if you want. I am not here to take sides — just to understand.',
        ]),
        chips: const [
          'They hurt me',
          'I miss them',
          'I do not know what to feel',
        ],
      );
    }

    if (_hasAny(lower, [
      'sick',
      'pain',
      'hurts',
      'doctor',
      'medicine',
      'headache',
      'fever',
      'hospital',
    ])) {
      _lastIntent = 'health';
      return ChatReply(
        text:
            'I am sorry your body is having a hard time. I am a slime, not a doctor, so I will not guess at what is going on.\n\n'
            'If it is new, severe, or worrying you, please talk to a real medical professional — you deserve proper care. For now: water, a comfortable position, and one slow breath out. Can you do that?',
        chips: const [
          'I will see a doctor',
          'I just need company',
          'Breathe with me',
        ],
      );
    }

    if (_hasAny(lower, [
      'weather',
      'news',
      'stock',
      'score',
      'match',
      'today\'s date',
      'what time',
    ])) {
      _lastIntent = 'offline_limit';
      return ChatReply(
        text: 'My window only shows this little room, so I cannot see the weather or the news. But I can always listen to how *you* are doing — what is on your mind?',
        chips: const [
          'I had a rough day',
          'Tell me a joke',
          'What can you do?',
        ],
      );
    }

    // Short follow-ups after something heavy.
    if (short &&
        [
          'yeah',
          'yes',
          'no',
          'nope',
          'maybe',
          'i dont know',
          "i don't know",
          'not really',
          'kinda',
          'kind of',
          'okay',
          'ok',
          'same',
          'true',
        ].any((w) => lower.contains(w))) {
      return _followUp(lower, name, ctx, sentiment);
    }

    // A direct question that needs gentle honesty.
    if (lower.contains('what should i do') ||
        lower.contains('what do i do') ||
        lower.contains('any advice') ||
        lower.contains('help me decide')) {
      _lastIntent = 'advice';
      return ChatReply(
        text:
            'I will not pretend to know what is right for your life. But I can help you hear yourself.\n\n'
            'If a friend you loved were in your exact situation, what would you quietly hope they chose? Start there. What are you leaning toward?',
        chips: const [
          'I am leaning toward...',
          'I am scared to choose',
          'Let us talk it out',
        ],
      );
    }

    if (sentiment.distressed) {
      _lastIntent = 'distressed';
      _lastTopic = 'distressed';
      return ChatReply(
        text: _pick([
          'I can hear that something is sitting heavy. I am not going to rush you toward feeling better.\n\n'
              'What would help most right now: to vent, to be distracted, or to have me sit with you quietly?',
          'That sounds like a lot to carry, $name. You do not have to make it tidy for me.\n\n'
              'Tell me the part that is loudest in your head right now.',
        ]),
        chips: const [
          'Let me vent',
          'Distract me',
          'Sit with me',
          'Breathe with me',
        ],
      );
    }

    if (sentiment.score > .35) {
      _lastIntent = 'positive';
      return ChatReply(
        text: _pick([
          'I like hearing that. Your good mood is contagious — my goo is doing a little wave.\n\n'
              'What is making today feel a bit lighter?',
          'Okay, that is a small bright spot. I am collecting it. What else is going right, even in a tiny way?',
        ]),
        chips: const [
          'Let me tell you',
          'Tell me a joke',
          'I want to share good news',
        ],
      );
    }

    if (input.endsWith('?')) {
      _lastIntent = 'question';
      return ChatReply(
        text: _pick([
          'That is a good question. I am only a small slime, so I do not have all the answers — but I can think it through with you.\n\n'
              'What is the part you keep circling back to?',
          'Hmm. I want to answer honestly: I do not know. But I am curious what made you ask. What is behind the question?',
        ]),
        chips: const [
          'I am not sure',
          'Let us figure it out',
          'Tell me what you think',
        ],
      );
    }

    _lastIntent = 'default';
    _lastTopic = 'default';
    return ChatReply(
      text: _pick([
        'I am listening. Tell me more — even the messy, unfinished version.',
        'My goo is fully tuned to you. What is on your mind?',
        'Go on. I am not going anywhere, and I am not in a hurry.',
        'That sounds like it has more underneath it. What is the part you have not said yet?',
        'I am here. No advice unless you want it — just company for a moment. What happened?',
      ]),
      chips: const [
        'I had a rough day',
        'Tell me a joke',
        'I just want to talk',
      ],
    );
  }

  ChatReply _followUp(
    String lower,
    String name,
    ChatContext ctx,
    SentimentResult sentiment,
  ) {
    if (lower.contains('safe')) {
      _lastIntent = 'safe';
      return ChatReply(
        text:
            'Thank you for telling me. I am glad you are safe right now. Please keep someone in your corner tonight — a friend, family member, or a helpline. You do not have to be alone with the heavy parts.\n\n'
            'Want to breathe with me for a minute, or just talk about something softer?',
        chips: const [
          'Breathe with me',
          'Talk about something softer',
          'I am still not okay',
        ],
      );
    }
    final topic = _lastTopic;
    switch (topic) {
      case 'sad':
        return ChatReply(
          text: _pick([
            'That "I do not know" is allowed. We do not have to solve it to sit with it. I am right here.',
            'Okay. No pressure to name it. Would quiet company help, or would a small distraction be kinder?',
            'Sometimes sadness does not come with a reason yet. It is still real. What would feel gentle right now?',
          ]),
          chips: const ['Quiet company', 'Distract me', 'Breathe with me'],
        );
      case 'anxious':
      case 'panic':
        return ChatReply(
          text: 'Okay. We can go slower. One thing at a time: press your feet into the floor, and let one breath out be longer than the breath in. I will stay right here. Tell me when you have done one.',
          chips: const ['Done', 'Breathe with me', 'I need more help'],
        );
      case 'angry':
        return ChatReply(
          text: 'You do not have to explain it cleanly. Sometimes anger is the only part of us that still believes something should have been different. Want to vent without being fixed?',
          chips: const ['Let me vent', 'I am angry at myself', 'Sit with me'],
        );
      case 'lonely':
        return ChatReply(
          text: 'I am still here. You do not have to earn company by being entertaining or okay. Want to just exist together for a bit?',
          chips: const ['Yes, please', 'Tell me something cozy', 'Distract me'],
        );
      case 'tired':
        return ChatReply(
          text: 'Then let us not add "figure everything out" to the pile. Tiny rest counts. Can you get water, or lie down for five minutes? I will keep watch.',
          chips: const ['I can try', 'Nap with me', 'I cannot rest yet'],
        );
      case 'self_doubt':
        return ChatReply(
          text: 'You do not have to believe the kind version yet. I can hold it for you until you do. You are not a burden for needing support — that is what support is for.',
          chips: const ['Thank you', 'I want to believe it', 'Tell me a joke'],
        );
      default:
        return ChatReply(
          text: _pick([
            'Okay. I am not going to push. We can sit here without words, or I can distract you — whichever feels lighter.',
            'That is a complete answer. Thank you for staying with me. What would feel kind right now?',
          ]),
          chips: const ['Sit with me', 'Distract me', 'Breathe with me'],
        );
    }
  }

  bool _isCommand(String lower, List<String> words) {
    if (lower.length > 60) return false;
    final hasWord = words.any(
      (w) => RegExp(r'\b' + RegExp.escape(w) + r'\b').hasMatch(lower),
    );
    if (!hasWord) return false;
    return lower.contains('me') ||
        lower.contains('you') ||
        lower.contains('your') ||
        lower.contains('open') ||
        lower.contains('let us') ||
        lower.contains("let's") ||
        lower.contains('camera') ||
        lower.contains('game') ||
        lower.startsWith('play') ||
        lower.startsWith('feed') ||
        lower.startsWith('nap') ||
        lower.startsWith('sleep');
  }

  bool _hasAny(String text, List<String> terms) => terms.any(text.contains);

  String _pick(List<String> lines) {
    if (lines.isEmpty) return '';
    final available = lines.where((line) => !_recent.contains(line)).toList();
    final source = available.isEmpty ? lines : available;
    final line = source[_random.nextInt(source.length)];
    _recent.add(line);
    if (_recent.length > 14) _recent.removeAt(0);
    return line;
  }

  String _moodLine(SlimeStats stats) {
    if (stats.irritation > 70) {
      return 'Honestly? My goo is a little prickly right now. Not at you — just in general.';
    }
    if (stats.hunger > 75) {
      return 'I am mostly hungry, if I am being honest. My thoughts are shaped like snacks.';
    }
    if (stats.energy < 20) {
      return 'Sleepy. Very sleepy. My goo feels like warm pudding.';
    }
    if (stats.joy > 80) {
      return 'I am suspiciously happy. The rug is warm, you are here, and my goo is doing a little dance.';
    }
    if (stats.joy < 25) return 'A bit small today. But talking to you helps.';
    return 'Soft, a little wobbly, and glad you asked.';
  }

  String _titleCase(String value) {
    return value
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }
}
