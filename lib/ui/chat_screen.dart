import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/chat_brain.dart';
import '../core/models.dart';
import '../core/palette.dart';
import 'breathing_sheet.dart';
import 'bubble_pop_screen.dart';
import 'feed_screen.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

class ChatScreen extends StatefulWidget {
  final AppState app;
  final ValueChanged<int> onTab;

  const ChatScreen({super.key, required this.app, required this.onTab});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _lastCount = widget.app.messages.length;
    widget.app.addListener(_onAppChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToEnd(jump: true),
    );
  }

  @override
  void dispose() {
    widget.app.removeListener(_onAppChanged);
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onAppChanged() {
    final count = widget.app.messages.length;
    if (count != _lastCount) {
      _lastCount = count;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
    }
  }

  void _scrollToEnd({bool jump = false}) {
    if (!_scroll.hasClients) return;
    final target = _scroll.position.maxScrollExtent;
    if (jump) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _input.clear();
    _focus.requestFocus();
    final reply = await widget.app.sendChat(text);
    if (!mounted) return;
    _handleAction(reply);
  }

  Future<void> _handleAction(ChatReply reply) async {
    switch (reply.action) {
      case ChatAction.openFeed:
        await openFeed(context, widget.app);
        break;
      case ChatAction.openPlay:
        await openBubblePop(context, widget.app);
        break;
      case ChatAction.sleep:
        widget.app.sleep();
        widget.onTab(0);
        break;
      case ChatAction.settings:
        widget.onTab(3);
        break;
      case ChatAction.home:
        widget.onTab(0);
        break;
      case ChatAction.breathing:
        await showBreathingSheet(context, widget.app);
        break;
      case ChatAction.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.app,
      builder: (context, _) {
        final app = widget.app;
        final messages = app.messages;
        ChatMessage? lastSlime;
        for (final message in messages.reversed) {
          if (!message.isUser) {
            lastSlime = message;
            break;
          }
        }
        final chips = (lastSlime == null || app.typing)
            ? <String>[]
            : _chipsFor(lastSlime.text);
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.bgTop, Palette.bgMid, Color(0xFFFBE6EA)],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _ChatHeader(
                  app: app,
                  onBreathe: () => showBreathingSheet(context, app),
                ),
                Expanded(
                  child: messages.isEmpty
                      ? _EmptyChat(app: app, onPrompt: _send)
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          itemCount: messages.length + (app.typing ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == messages.length) {
                              return _TypingBubble(app: app);
                            }
                            final message = messages[index];
                            return AnimatedSwitcher(
                              key: ValueKey(
                                'msg-$index-${message.isUser ? 0 : 1}',
                              ),
                              duration: const Duration(milliseconds: 320),
                              switchInCurve: Curves.easeOutBack,
                              switchOutCurve: Curves.easeIn,
                              transitionBuilder: (child, animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: child,
                                );
                              },
                              child: _MessageBubble(
                                app: app,
                                message: message,
                                onHelpline: _openHelpline,
                                onBreathe: () =>
                                    showBreathingSheet(context, app),
                              ),
                            );
                          },
                        ),
                ),
                if (chips.isNotEmpty)
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: chips.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        return Center(
                          child: SoftPill(
                            text: chips[index],
                            color: Palette.paper.withValues(alpha: .9),
                            textColor: Palette.mintDeep,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 8,
                            ),
                          ).withTap(() => _send(chips[index])),
                        );
                      },
                    ),
                  ),
                _Composer(
                  controller: _input,
                  focus: _focus,
                  enabled: !app.typing,
                  onSend: () => _send(_input.text),
                  onBreathe: () => showBreathingSheet(context, app),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<String> _chipsFor(String text) {
    if (text.contains('breathe') || text.contains('breath')) {
      return const ['Start breathing', 'I feel panicky', 'Maybe later'];
    }
    if (text.contains('rough day') || text.contains('heavy')) {
      return const [
        'I want to talk about it',
        'Distract me',
        'Just sit with me',
      ];
    }
    return const [
      'I had a rough day',
      'Can we breathe together?',
      'Tell me a joke',
      'How are you?',
    ];
  }

  Future<void> _openHelpline() async {
    final uri = Uri.parse('https://findahelpline.com');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open the helpline page. Please search "findahelpline" in your browser.',
          ),
        ),
      );
    }
  }
}

extension on SoftPill {
  Widget withTap(VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: this,
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  final AppState app;
  final VoidCallback onBreathe;

  const _ChatHeader({required this.app, required this.onBreathe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Palette.paper.withValues(alpha: .85),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: Palette.ink.withValues(alpha: .06),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: MiniMochi(skin: app.skin, mood: app.mood, size: 40),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Talk to ${app.slimeName}', style: AppTheme.display(20)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Palette.mintDeep,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'here for you, always',
                      style: AppTheme.label(10.5, color: Palette.inkFaint),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '· ${app.moodLabel}',
                      style: AppTheme.label(10.5, color: Palette.inkFaint),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onBreathe,
            tooltip: 'Breathe together',
            icon: const Icon(Icons.air_rounded),
            color: Palette.mintDeep,
            style: IconButton.styleFrom(
              backgroundColor: Palette.mint.withValues(alpha: .12),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  final AppState app;
  final ValueChanged<String> onPrompt;

  const _EmptyChat({required this.app, required this.onPrompt});

  @override
  Widget build(BuildContext context) {
    const prompts = [
      'I had a rough day',
      'Can we breathe together?',
      'Tell me a joke',
      'What can you do?',
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      children: [
        SoftCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('🫂', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No fixing required.',
                      style: AppTheme.display(21),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                "I'm ${app.slimeName}. I am small, squishy, and quite good at listening. "
                "Tell me the tidy version or the messy version — I can hold either. "
                "I can also take you to snacks, games, or a breathing exercise if words feel like too much.",
                style: AppTheme.body(13.5, height: 1.5, color: Palette.inkSoft),
              ),
              const SizedBox(height: 14),
              Text(
                'A soft place to start',
                style: AppTheme.label(
                  11,
                  color: Palette.inkFaint,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final prompt in prompts)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onPrompt(prompt),
                        borderRadius: BorderRadius.circular(999),
                        child: SoftPill(
                          text: prompt,
                          color: Palette.mint.withValues(alpha: .1),
                          textColor: Palette.mintDeep,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            'Mochi is a companion, not a therapist or crisis service. '
            'If you are in immediate danger, contact local emergency services or a trusted person.',
            style: AppTheme.body(11, height: 1.4, color: Palette.inkFaint),
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final AppState app;
  final ChatMessage message;
  final VoidCallback onHelpline;
  final VoidCallback onBreathe;

  const _MessageBubble({
    required this.app,
    required this.message,
    required this.onHelpline,
    required this.onBreathe,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(left: 54, bottom: 9),
          padding: const EdgeInsets.fromLTRB(15, 11, 15, 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6BD8B2), Color(0xFF45B993)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
            boxShadow: [
              BoxShadow(
                color: Palette.mintDeep.withValues(alpha: .18),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Text(
            message.text,
            style: AppTheme.body(
              14,
              color: Colors.white,
              height: 1.4,
              weight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            margin: const EdgeInsets.only(top: 3, right: 8),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Palette.paper.withValues(alpha: .9),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: MiniMochi(
              skin: app.skin,
              mood: message.crisis ? Mood.sad : app.mood,
              size: 30,
            ),
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(right: 26),
                  padding: const EdgeInsets.fromLTRB(15, 11, 15, 12),
                  decoration: BoxDecoration(
                    color: message.crisis
                        ? const Color(0xFFFFE8EA)
                        : Palette.paper.withValues(alpha: .96),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      topRight: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                    border: Border.all(
                      color: message.crisis
                          ? Palette.danger.withValues(alpha: .25)
                          : Colors.white,
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Palette.ink.withValues(alpha: .055),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: AppTheme.body(
                      14,
                      height: 1.46,
                      color: message.crisis
                          ? const Color(0xFF7D3542)
                          : Palette.ink,
                    ),
                  ),
                ),
                if (message.crisis) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MochiButton(
                        label: 'Find a helpline',
                        icon: Icons.phone_in_talk_rounded,
                        compact: true,
                        onTap: onHelpline,
                      ),
                      MochiButton(
                        label: 'Breathe with me',
                        icon: Icons.air_rounded,
                        compact: true,
                        primary: false,
                        onTap: onBreathe,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  final AppState app;

  const _TypingBubble({required this.app});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Palette.paper.withValues(alpha: .9),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: MiniMochi(skin: app.skin, size: 28),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: Palette.paper.withValues(alpha: .96),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (_controller.value - i * .18) % 1.0;
            final lift = phase < .5 ? phase * 2 : (1 - phase) * 2;
            return Transform.translate(
              offset: Offset(0, -lift * 3),
              child: Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  color: Palette.mintDeep.withValues(alpha: .35 + lift * .45),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final bool enabled;
  final VoidCallback onSend;
  final VoidCallback onBreathe;

  const _Composer({
    required this.controller,
    required this.focus,
    required this.enabled,
    required this.onSend,
    required this.onBreathe,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            onPressed: onBreathe,
            tooltip: 'Breathe',
            icon: const Icon(Icons.self_improvement_rounded),
            color: Palette.lavender,
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, maxHeight: 132),
              decoration: BoxDecoration(
                color: Palette.paper.withValues(alpha: .95),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: Palette.ink.withValues(alpha: .055),
                    blurRadius: 16,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
              child: TextField(
                controller: controller,
                focusNode: focus,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: AppTheme.body(14, height: 1.35),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: enabled
                      ? 'Tell Mochi anything…'
                      : 'Mochi is thinking…',
                  hintStyle: AppTheme.body(13.5, color: Palette.inkFaint),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? onSend : null,
              borderRadius: BorderRadius.circular(99),
              child: Ink(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: Palette.primaryButton,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x332E9F7E),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_upward_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
