# Mochi the Slime

A soft little virtual companion for Windows and Android, built with Flutter.
Mochi lives in a pastel room, reacts to pokes, tickles, drags and shakes, eats
photos of real snacks after a careful "pixel sniff", and listens when the day
feels heavy.

## What is inside

- **A reactive slime** painted entirely with Flutter canvas code: breathing,
  blinking, mood-driven squash-and-stretch, animated expressions, speech
  bubbles, particles and a gently glowing body.
- **Teasing with boundaries** - poke, double-tap, tickle, hold, rub, drag or
  shake the slime. Too much teasing makes Mochi huffy; saying sorry helps.
- **Photo feeding** - pick a camera or gallery image, watch Mochi examine colour,
  brightness and texture cues, then accept or refuse the snack.
- **A local snackbook** - accepted and rejected meals are saved with their photo,
  verdict and notes.
- **Emotional-support chat** - a hand-written reflective-listening engine with
  grounding tools, crisis-aware language and optional navigation commands.
- **Care and play** - a care sheet, a guided breathing exercise, a bubble-popping
  mini-game, sleep, cleaning and unlockable slime skins.
- **Local-first storage** - stats, settings, chats and snackbook photos stay on
  the device unless you explicitly enable the optional cloud brain.

## Run on Windows

```powershell
flutter pub get
flutter run -d windows
```

Build a release bundle:

```powershell
flutter build windows --release
```

The executable is written to:

```text
build/windows/x64/runner/Release/mochi_slime.exe
```

The Windows window wants to open at 468 x 840 with the title **Mochi the
Slime**. If that does not fit the monitor's work area (small screens or high
display scaling), the runner shrinks it, keeps every edge on screen and centres
it, so the bottom navigation never hides under the taskbar. The window is
DPI-aware, so at 100% scaling it stays 468 x 840.

## Run on Android

Install the Android SDK (compile SDK 36, build tools, platform tools) and a
JDK 17, then point Flutter at them:

```powershell
flutter config --android-sdk <path-to-android-sdk>
flutter doctor --android-licenses
flutter build apk --release
```

Make sure `JAVA_HOME` points at the JDK 17 install before building. On Windows,
this project keeps `kotlin.incremental=false` and
`org.gradle.unsafe.configuration-cache=false` in `android/gradle.properties`: the
Kotlin incremental cache can fail to close and break repeat builds otherwise.

The APK is written to `build/app/outputs/flutter-apk/app-release.apk` (about
57 MB, `arm64-v8a`, `armeabi-v7a` and `x86_64`). The app is portrait-only,
requests internet access for the optional cloud brain, and stores photos and
chats locally.

> **Signing note:** the current release APK is signed with Flutter's debug
> keystore, which is fine for sideloading and personal use. To publish on Google
> Play, add a release keystore in `android/app/build.gradle.kts` (or
> `build.gradle`) and rebuild.

## Optional cloud brain

Chat works fully offline. To use an OpenAI-compatible endpoint instead, open
**Settings**, turn on the cloud brain, and enter the endpoint, model and API key.
The key is stored with the app's local preferences and is only sent to the
endpoint you configure. Photo analysis is always local.

## Privacy and safety

Mochi is a companion, not a therapist or an emergency service. Chats that
suggest a crisis are answered with grounding language and signposting to real
human help. No account, ads or analytics are included.

## Project layout

```text
lib/
  core/       state, models, persistence, audio, food analysis, chat engine
  ui/         room, chat, feeding, snackbook, settings and mini-games
  ui/widgets/ shared buttons, cards, room painter and the slime painter
assets/
  audio/      procedural sound cues and the cozy music loop
  images/     app icon
  fonts/      Fredoka
```

## Tests

```powershell
flutter test
```
