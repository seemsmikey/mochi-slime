import 'dart:math';

import 'models.dart';

/// Mochi's voice: warm, a little dramatic, always on your side.
class SpeechLines {
  SpeechLines._();

  static final Random _random = Random();

  static String pick(List<String> lines) =>
      lines[_random.nextInt(lines.length)];

  static String poke(Mood mood, String name) {
    switch (mood) {
      case Mood.angry:
      case Mood.annoyed:
        return pick([
          'Hmph. I am not a bubble-wrap sheet.',
          'Poke me one more time. I dare you.',
          'My patience is wobbling, $name.',
          'I saw that. My goo has eyes.',
        ]);
      case Mood.sad:
        return pick([
          '…oh. Hi. That was a soft poke.',
          'I was feeling small. You found me anyway.',
          'Can you just… sit with me for a bit?',
        ]);
      case Mood.sleepy:
        return pick([
          'mmph… five more minutes…',
          'I was dreaming of tiny sandwiches…',
        ]);
      case Mood.scared:
        return pick([
          'EEP. My insides did a little flip.',
          'You startled my jelly!',
        ]);
      default:
        return pick([
          'Boing! …oh. It is you.',
          'Hehe—my goo is still wobbling.',
          'Poke received. Cuteness levels stable.',
          'That tickled my entire everything.',
          'Again? Okay, but only because it is you.',
        ]);
    }
  }

  static String tickle(Mood mood) {
    if (mood == Mood.angry || mood == Mood.annoyed) {
      return pick([
        'I—hehe—NO. I am trying to be mad at you!',
        'Stop! My grumpy face is losing power!',
      ]);
    }
    if (mood == Mood.sleepy) {
      return pick([
        'hehe—waking me with tickles? bold.',
        'mm—that is a dangerous way to wake a slime.',
      ]);
    }
    return pick([
      'Ehehehe—okay okay—my goo is giggling!',
      'Ahh! Not the squishy sides!',
      'Eeehee—I am gonna melt into a puddle!',
      'Tickle detected. Dignity: lost.',
      'Hehe—stop, I am—hehe—seriously, keep going.',
    ]);
  }

  static String rub(Mood mood, String name) {
    switch (mood) {
      case Mood.angry:
        return pick([
          '…I am still mad. But that is a very good head rub.',
          'Okay. Okay. My grumpiness is dissolving a little.',
          'You are lucky you have warm hands, $name.',
        ]);
      case Mood.sad:
        return pick([
          'Mmm… that helps more than you know.',
          'My whole goo feels a little lighter.',
          'Stay a little longer? Please?',
        ]);
      case Mood.sleepy:
        return pick(['mmm… right there… zzz…', 'soft… warm… perfect…']);
      case Mood.loved:
        return pick([
          'I am basically a puddle of gratitude right now.',
          'If I had a heart, it would be doing the wave.',
        ]);
      default:
        return pick([
          'Mmm… right there. Yes. Exactly there.',
          'My goo is turning into warm honey.',
          'You have excellent petting technique, $name.',
          'I am going to purr. It might sound like a kettle.',
          'That is the good stuff. Ten out of ten squishes.',
        ]);
    }
  }

  static String drag() {
    return pick([
      'Wheee—where are we going?',
      'I am a liquid, not luggage! …okay this is fun.',
      'My goo is stretching. So undignified. So delightful.',
      'Carry me to the snack cupboard, please.',
    ]);
  }

  static String doubleTap() {
    return pick([
      '!! My soul left my goo for a second.',
      'EEP—hello?! You startled my entire personality.',
      'Two taps? That is a whole conversation in slime.',
    ]);
  }

  static String shake() {
    return pick([
      'Whoa—the whole room just did a flip.',
      'My jelly is orbiting my bones. Wait. I do not have bones.',
      'Everything is wobbly. More than usual. Which is saying something.',
    ]);
  }

  static String hold(Mood mood) {
    if (mood == Mood.angry) {
      return pick(['…fine. This is a truce. Do not make it weird.']);
    }
    return pick([
      'Mmm. Do not let go yet.',
      'I can hear your heartbeat from here. It is nice.',
      'This is my favorite kind of quiet.',
    ]);
  }

  static String boundary(String name) {
    return pick([
      'Okay—that is enough for now. My body is mine, even if it is squishy. Can we do something softer?',
      'Hey. I need a little space. Not because I do not like you—because I do. Let us pause the poking.',
      'My goo says stop. I am listening to it. You can listen too, $name.',
    ]);
  }

  static String forgiven() {
    return pick([
      'Okay… I forgive you. But be gentle with me, okay? My insides are 90% feelings.',
      'Apology accepted. Bring it in for a soft hug?',
      'Grudge levels dropping… dropping… aaaand gone. Thank you.',
    ]);
  }

  static String idle(Mood mood, String name) {
    switch (mood) {
      case Mood.hungry:
        return pick([
          'My tummy is making bubble noises. Is that a snack I smell?',
          'I could really go for a photo of something delicious.',
          'A snack. A nibble. A crumb. Anything.',
          'I am not saying I am hungry. I am saying the walls look tasty.',
        ]);
      case Mood.sleepy:
        return pick([
          'My eyelids weigh a thousand tiny sandwiches…',
          'I might just… melt into a nap…',
          'Five more minutes. Or five more hours. Same thing.',
        ]);
      case Mood.sad:
        return pick([
          'The room feels a little quieter today.',
          'I could use a soft pat. If you have one spare.',
          'I am here. Just feeling a bit see-through.',
        ]);
      case Mood.loved:
        return pick([
          'You are my favorite person in this entire room.',
          'I have decided. You are officially my best friend.',
          'My goo is full of little hearts. It is embarrassing.',
        ]);
      case Mood.excited:
        return pick([
          'Something good is going to happen. I can feel it in my jelly.',
          'I am vibrating at a frequency that is mostly joy.',
        ]);
      case Mood.annoyed:
        return pick([
          'I am fine. My face just looks like this now.',
          'I am not sulking. I am marinating.',
        ]);
      case Mood.angry:
        return pick(['I need a minute. And maybe a snack.', 'Hmph.']);
      default:
        return pick([
          'Hi, $name. I am just being a slime. It is going great.',
          'The sunbeam moved. I moved with it. Productive day.',
          'I have been thinking about snacks. And also you. Mostly snacks.',
          'Do not mind me. Just existing, softly.',
          'If you listen closely, you can hear my goo settling.',
          'I saved you the warmest spot on the rug.',
        ]);
    }
  }
}
