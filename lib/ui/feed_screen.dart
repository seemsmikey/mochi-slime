import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_state.dart';
import '../core/food_analyzer.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

Future<void> openFeed(
  BuildContext context,
  AppState app, {
  VoidCallback? onOpenSnackbook,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => FeedScreen(app: app, onOpenSnackbook: onOpenSnackbook),
    ),
  );
}

class _AnalyzeRequest {
  final Uint8List bytes;
  final String? name;

  const _AnalyzeRequest(this.bytes, this.name);
}

FoodAnalysis _analyzeInIsolate(_AnalyzeRequest request) {
  return FoodAnalyzer.analyze(request.bytes, sourceName: request.name);
}

class FeedScreen extends StatefulWidget {
  final AppState app;
  final VoidCallback? onOpenSnackbook;

  const FeedScreen({super.key, required this.app, this.onOpenSnackbook});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _bytes;
  FoodAnalysis? _analysis;
  FoodVerdict? _verdict;
  bool _busy = false;
  bool _feeding = false;
  bool _fed = false;
  String? _error;
  String _busyLabel = 'Sniffing the pixels…';

  @override
  void initState() {
    super.initState();
    _verdict = null;
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy || _feeding) return;
    setState(() {
      _error = null;
      _busy = true;
      _analysis = null;
      _verdict = null;
      _fed = false;
      _busyLabel = source == ImageSource.camera
          ? 'Waiting for the camera…'
          : 'Opening your photos…';
    });
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (picked == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _busyLabel = 'Sniffing the pixels…';
      });
      final analysis = await compute(
        _analyzeInIsolate,
        _AnalyzeRequest(bytes, picked.name),
      );
      if (!mounted) return;
      setState(() {
        _analysis = analysis;
        _verdict = FoodAnalyzer.evaluate(analysis);
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = source == ImageSource.camera
            ? "The camera is not available here. Try the photo library instead."
            : "I could not open that photo. Try another one?";
      });
    }
  }

  Future<void> _feed() async {
    final analysis = _analysis;
    final verdict = _verdict;
    final bytes = _bytes;
    if (analysis == null ||
        verdict == null ||
        bytes == null ||
        _feeding ||
        _fed) {
      return;
    }
    setState(() => _feeding = true);
    await widget.app.feed(food: analysis, verdict: verdict, photoBytes: bytes);
    if (!mounted) return;
    setState(() {
      _feeding = false;
      _fed = true;
    });
  }

  void _reset() {
    setState(() {
      _bytes = null;
      _analysis = null;
      _verdict = null;
      _fed = false;
      _error = null;
      _busy = false;
      _feeding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.bgTop,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.bgTop, Palette.bgMid, Color(0xFFF8DFE5)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _Header(onClose: () => Navigator.of(context).maybePop()),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  child: _buildBody(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_busy) {
      return _AnalyzingView(
        key: const ValueKey('busy'),
        label: _busyLabel,
        app: widget.app,
      );
    }
    if (_fed) {
      return _ResultView(
        key: const ValueKey('fed'),
        app: widget.app,
        verdict: _verdict!,
        analysis: _analysis!,
        onDone: () => Navigator.of(context).maybePop(),
        onSnackbook: () {
          Navigator.of(context).maybePop();
          widget.onOpenSnackbook?.call();
        },
        onAgain: _reset,
      );
    }
    if (_analysis != null) {
      return _ExamineView(
        key: const ValueKey('examine'),
        app: widget.app,
        bytes: _bytes!,
        analysis: _analysis!,
        verdict: _verdict!,
        feeding: _feeding,
        onFeed: _feed,
        onAgain: _reset,
      );
    }
    return _PickerView(
      key: const ValueKey('picker'),
      error: _error,
      onCamera: () => _pick(ImageSource.camera),
      onGallery: () => _pick(ImageSource.gallery),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;

  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 16, 2),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            color: Palette.inkSoft,
            tooltip: 'Close',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Snack check', style: AppTheme.display(22)),
                Text(
                  'Mochi always examines the photo first.',
                  style: AppTheme.label(11, color: Palette.inkFaint),
                ),
              ],
            ),
          ),
          const SoftPill(
            text: 'photos stay here',
            icon: Icons.lock_rounded,
            color: Color(0xB3FFFDF8),
          ),
        ],
      ),
    );
  }
}

class _PickerView extends StatelessWidget {
  final String? error;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _PickerView({
    super.key,
    required this.error,
    required this.onCamera,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        children: [
          _DashedCard(
            child: Column(
              children: [
                const SizedBox(height: 12),
                Text('🥕', style: TextStyle(fontSize: 54)),
                const SizedBox(height: 8),
                Text(
                  'Show me something delicious',
                  textAlign: TextAlign.center,
                  style: AppTheme.display(21),
                ),
                const SizedBox(height: 7),
                Text(
                  'A snack, a meal, a suspicious leftovers container. '
                  'I will look at colour, texture and vibe, then decide if my goo approves.',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(
                    13,
                    height: 1.45,
                    color: Palette.inkSoft,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: MochiButton(
                        label: 'Camera',
                        icon: Icons.photo_camera_rounded,
                        onTap: onCamera,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MochiButton(
                        label: 'Photos',
                        icon: Icons.photo_library_rounded,
                        primary: false,
                        onTap: onGallery,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        12,
                        color: Palette.danger,
                        height: 1.4,
                      ),
                    ),
                  ),
                Text(
                  'No uploads. No cloud. Just Mochi squinting at your photo.',
                  textAlign: TextAlign.center,
                  style: AppTheme.label(10.5, color: Palette.inkFaint),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🔎', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What Mochi notices',
                        style: AppTheme.label(
                          12.5,
                          color: Palette.ink,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Brightness, dominant colours, edge texture, and little filename hints. '
                        'It is a playful guess, never real nutrition advice.',
                        style: AppTheme.body(
                          12.5,
                          color: Palette.inkSoft,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyzingView extends StatefulWidget {
  final String label;
  final AppState app;

  const _AnalyzingView({super.key, required this.label, required this.app});

  @override
  State<_AnalyzingView> createState() => _AnalyzingViewState();
}

class _AnalyzingViewState extends State<_AnalyzingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _line = 0;

  static const _lines = [
    'Sniffing the pixels…',
    'Checking the crunch-to-squish ratio…',
    'Asking my goo for a second opinion…',
    'Consulting the tiny snack council…',
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _tickLines();
  }

  Future<void> _tickLines() async {
    while (mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() => _line = (_line + 1) % _lines.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Transform.rotate(
                  angle: (_controller.value - .5) * .12,
                  child: SizedBox(
                    width: 150,
                    height: 150,
                    child: CustomPaint(
                      painter: SlimePainter(
                        skin: widget.app.skin,
                        mood: Mood.curious,
                        t: _controller.value,
                        squash: 0,
                        blink: 0,
                        breathe: 0,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            Text('Examining…', style: AppTheme.display(22)),
            const SizedBox(height: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: Text(
                _lines[_line],
                key: ValueKey(_line),
                textAlign: TextAlign.center,
                style: AppTheme.body(13, color: Palette.inkSoft),
              ),
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                minHeight: 7,
                borderRadius: BorderRadius.all(Radius.circular(99)),
                backgroundColor: Color(0x2255C7A3),
                color: Palette.mint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamineView extends StatelessWidget {
  final AppState app;
  final Uint8List bytes;
  final FoodAnalysis analysis;
  final FoodVerdict verdict;
  final bool feeding;
  final VoidCallback onFeed;
  final VoidCallback onAgain;

  const _ExamineView({
    super.key,
    required this.app,
    required this.bytes,
    required this.analysis,
    required this.verdict,
    required this.feeding,
    required this.onFeed,
    required this.onAgain,
  });

  @override
  Widget build(BuildContext context) {
    final tastes = analysis.taste.strongest.take(4).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Container(
                  height: 270,
                  width: double.infinity,
                  color: Palette.mintLight.withValues(alpha: .25),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text('🖼️', style: TextStyle(fontSize: 46)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.paper.withValues(alpha: .92),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        analysis.emoji,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          analysis.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.label(
                            12,
                            color: Palette.ink,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: SoftPill(
                  text: '${(analysis.confidence * 100).round()}% sure',
                  icon: Icons.auto_awesome_rounded,
                  color: Palette.paper.withValues(alpha: .92),
                  textColor: Palette.mintDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SoftCard(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MiniMochi(skin: app.skin, mood: Mood.curious, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Mochi's read", style: AppTheme.display(17)),
                          Text(
                            'sniffed locally, with great seriousness',
                            style: AppTheme.label(
                              10.5,
                              color: Palette.inkFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final observation in analysis.observations.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Icon(
                            Icons.circle,
                            size: 5,
                            color: Palette.mintDeep,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            observation,
                            style: AppTheme.body(
                              12.7,
                              color: Palette.inkSoft,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  analysis.note,
                  style: AppTheme.body(
                    13,
                    color: Palette.ink,
                    height: 1.45,
                    weight: FontWeight.w500,
                  ),
                ),
                if (tastes.isNotEmpty) ...[
                  const SoftDivider(),
                  Text(
                    'Taste guess',
                    style: AppTheme.label(
                      11.5,
                      color: Palette.inkFaint,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  for (final taste in tastes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 62,
                            child: Text(
                              taste.key,
                              style: AppTheme.label(11, color: Palette.inkSoft),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: taste.value.clamp(0.0, 1.0),
                                minHeight: 8,
                                backgroundColor: _tasteColor(taste.key)
                                    .withValues(alpha: .14),
                                color: _tasteColor(taste.key),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(taste.value * 100).round()}',
                            style: AppTheme.label(10, color: Palette.inkFaint),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: verdict.accepted
                  ? Palette.mint.withValues(alpha: .1)
                  : Palette.danger.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: verdict.accepted
                    ? Palette.mint.withValues(alpha: .28)
                    : Palette.danger.withValues(alpha: .2),
              ),
            ),
            child: Row(
              children: [
                Text(verdict.emoji, style: const TextStyle(fontSize: 30)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verdict.title,
                        style: AppTheme.display(
                          16,
                          color: verdict.accepted
                              ? Palette.mintDeep
                              : Palette.danger,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        verdict.accepted
                            ? 'My goo has reached a preliminary verdict. Want to feed it to me?'
                            : 'This does not seem edible. I can still try, but my goo has lodged a complaint.',
                        style: AppTheme.body(
                          12,
                          color: Palette.inkSoft,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: MochiButton(
                  label: feeding
                      ? 'Munching…'
                      : (verdict.accepted ? 'Feed Mochi' : 'Offer it anyway'),
                  icon: feeding ? null : Icons.restaurant_rounded,
                  onTap: feeding ? null : onFeed,
                  leading: feeding
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              MochiButton(
                label: 'Another',
                icon: Icons.refresh_rounded,
                primary: false,
                onTap: onAgain,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Nothing is uploaded. The photo is saved only if Mochi eats it.',
              style: AppTheme.label(10.5, color: Palette.inkFaint),
            ),
          ),
        ],
      ),
    );
  }

  Color _tasteColor(String key) {
    switch (key) {
      case 'sweet':
        return Palette.pinkDeep;
      case 'sour':
        return Palette.butter;
      case 'bitter':
        return const Color(0xFF8C7B6B);
      case 'spicy':
        return Palette.danger;
      case 'salty':
        return Palette.lavender;
      case 'savoury':
        return Palette.peach;
      case 'fresh':
        return Palette.mint;
      case 'crunchy':
        return Palette.sky;
      default:
        return Palette.mintDeep;
    }
  }
}

class _ResultView extends StatelessWidget {
  final AppState app;
  final FoodVerdict verdict;
  final FoodAnalysis analysis;
  final VoidCallback onDone;
  final VoidCallback onSnackbook;
  final VoidCallback onAgain;

  const _ResultView({
    super.key,
    required this.app,
    required this.verdict,
    required this.analysis,
    required this.onDone,
    required this.onSnackbook,
    required this.onAgain,
  });

  @override
  Widget build(BuildContext context) {
    final score = verdict.score.clamp(0.0, 1.0);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.paper.withValues(alpha: .55),
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
              Text(verdict.emoji, style: const TextStyle(fontSize: 76)),
              Positioned(
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.paper,
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: [
                      BoxShadow(
                        color: Palette.ink.withValues(alpha: .08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    verdict.title,
                    style: AppTheme.label(
                      11.5,
                      color: Palette.ink,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            verdict.line,
            textAlign: TextAlign.center,
            style: AppTheme.body(14.5, height: 1.5, color: Palette.inkSoft),
          ),
          const SizedBox(height: 16),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(analysis.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        analysis.label,
                        style: AppTheme.label(
                          12.5,
                          color: Palette.ink,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${(score * 100).round()} / 100',
                      style: AppTheme.label(11, color: Palette.inkFaint),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: score,
                    minHeight: 9,
                    backgroundColor: Palette.mint.withValues(alpha: .12),
                    color: verdict.accepted ? Palette.mint : Palette.danger,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  verdict.accepted
                      ? 'Saved to the Snackbook. My goo is processing this emotionally.'
                      : 'Saved as a cautionary tale. My goo will recover.',
                  textAlign: TextAlign.center,
                  style: AppTheme.label(10.5, color: Palette.inkFaint),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: MochiButton(
              label: 'Back to the room',
              icon: Icons.cottage_rounded,
              onTap: onDone,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: MochiButton(
                  label: 'Snackbook',
                  icon: Icons.photo_library_rounded,
                  primary: false,
                  onTap: onSnackbook,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MochiButton(
                  label: 'Another snack',
                  icon: Icons.add_rounded,
                  primary: false,
                  onTap: onAgain,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashedCard extends StatelessWidget {
  final Widget child;

  const _DashedCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          color: Palette.paper.withValues(alpha: .62),
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      const Radius.circular(28),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = Palette.mintDeep.withValues(alpha: .28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + 7).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += 13;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
