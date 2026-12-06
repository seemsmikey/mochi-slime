import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/palette.dart';
import 'widgets/common.dart';
import 'widgets/slime_stage.dart';

class SettingsScreen extends StatefulWidget {
  final AppState app;

  const SettingsScreen({super.key, required this.app});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _userName;
  late final TextEditingController _slimeName;
  late final TextEditingController _endpoint;
  late final TextEditingController _model;
  late final TextEditingController _key;
  bool _showKey = false;

  @override
  void initState() {
    super.initState();
    final settings = widget.app.settings;
    _userName = TextEditingController(text: settings.userName);
    _slimeName = TextEditingController(text: widget.app.stats.slimeName);
    _endpoint = TextEditingController(text: settings.aiEndpoint);
    _model = TextEditingController(text: settings.aiModel);
    _key = TextEditingController(text: settings.aiKey);
  }

  @override
  void dispose() {
    _userName.dispose();
    _slimeName.dispose();
    _endpoint.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  void _saveNames() {
    widget.app.setUserName(_userName.text);
    widget.app.setSlimeName(_slimeName.text);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Names saved. Mochi is very pleased.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.app,
      builder: (context, _) {
        final app = widget.app;
        final settings = app.settings;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.bgTop, Palette.bgMid, Color(0xFFF8E3E8)],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Settings', style: AppTheme.display(26)),
                          Text(
                            'Tune the room to your softness.',
                            style: AppTheme.label(11, color: Palette.inkFaint),
                          ),
                        ],
                      ),
                    ),
                    MiniMochi(skin: app.skin, mood: app.mood, size: 58),
                  ],
                ),
                const SizedBox(height: 16),
                _Card(
                  title: 'The two of you',
                  caption: 'Names are saved on this device only.',
                  child: Column(
                    children: [
                      _Field(
                        label: 'Your name',
                        controller: _userName,
                        hint: 'What should Mochi call you?',
                        onSubmitted: (_) => _saveNames(),
                      ),
                      const SizedBox(height: 10),
                      _Field(
                        label: "Mochi's name",
                        controller: _slimeName,
                        hint: 'Mochi',
                        onSubmitted: (_) => _saveNames(),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: MochiButton(
                          label: 'Save names',
                          icon: Icons.check_rounded,
                          compact: true,
                          onTap: _saveNames,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  title: 'Comfort settings',
                  child: Column(
                    children: [
                      _Toggle(
                        icon: Icons.volume_up_rounded,
                        title: 'Little sounds',
                        caption: 'Boings, purrs and munching',
                        value: settings.soundOn,
                        onChanged: (value) =>
                            app.updateSettings(soundOn: value),
                      ),
                      _Toggle(
                        icon: Icons.music_note_rounded,
                        title: 'Cosy music',
                        caption: 'A very quiet loop for the room',
                        value: settings.musicOn,
                        onChanged: (value) =>
                            app.updateSettings(musicOn: value),
                      ),
                      _Toggle(
                        icon: Icons.vibration_rounded,
                        title: 'Haptics',
                        caption: 'Soft taps on mobile',
                        value: settings.hapticsOn,
                        onChanged: (value) =>
                            app.updateSettings(hapticsOn: value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  title: 'Colours',
                  caption: 'Unlocked by spending soft time together.',
                  child: Column(
                    children: [
                      for (final skin in SlimeSkin.all) ...[
                        _SkinTile(
                          skin: skin,
                          selected: app.stats.skinId == skin.id,
                          unlocked: app.skinUnlocked(skin),
                          bond: app.stats.bond,
                          onTap: () {
                            app.setSkin(skin.id);
                            if (!app.skinUnlocked(skin)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${skin.name} needs ${skin.bondRequired} bond.',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        if (skin != SlimeSkin.all.last)
                          const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  title: 'Cloud brain (optional)',
                  caption:
                      'Off by default. Mochi works fully offline without it.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Toggle(
                        icon: Icons.cloud_outlined,
                        title: 'Use a cloud model',
                        caption: 'OpenAI-compatible endpoint',
                        value: settings.cloudBrain,
                        onChanged: (value) =>
                            app.updateSettings(cloudBrain: value),
                      ),
                      AnimatedCrossFade(
                        firstChild: const SizedBox(width: double.infinity),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Column(
                            children: [
                              _Field(
                                label: 'Endpoint',
                                controller: _endpoint,
                                hint: 'https://api.openai.com/v1',
                                keyboardType: TextInputType.url,
                                onSubmitted: (value) =>
                                    app.updateSettings(aiEndpoint: value),
                              ),
                              const SizedBox(height: 10),
                              _Field(
                                label: 'Model',
                                controller: _model,
                                hint: 'gpt-4o-mini',
                                onSubmitted: (value) =>
                                    app.updateSettings(aiModel: value),
                              ),
                              const SizedBox(height: 10),
                              _Field(
                                label: 'API key',
                                controller: _key,
                                hint: 'sk-…',
                                obscure: !_showKey,
                                onSubmitted: (value) =>
                                    app.updateSettings(aiKey: value),
                                suffix: IconButton(
                                  onPressed: () =>
                                      setState(() => _showKey = !_showKey),
                                  icon: Icon(
                                    _showKey
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                    size: 18,
                                    color: Palette.inkFaint,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: MochiButton(
                                  label: 'Save cloud settings',
                                  icon: Icons.cloud_done_rounded,
                                  compact: true,
                                  onTap: () {
                                    app.updateSettings(
                                      aiEndpoint: _endpoint.text,
                                      aiModel: _model.text,
                                      aiKey: _key.text,
                                    );
                                    FocusScope.of(context).unfocus();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Cloud settings saved.'),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Your key is stored locally. Messages are only sent to the endpoint you provide '
                                'when cloud brain is on. Crisis messages always use the offline safety response.',
                                style: AppTheme.body(
                                  11.5,
                                  color: Palette.inkFaint,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        crossFadeState: settings.cloudBrain
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 240),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  title: 'A gentle note',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mochi is a virtual companion, not a therapist, doctor or emergency service. '
                        'The feelings are simulated; the care is real. If you are in crisis, please reach out to someone '
                        'you trust or a local helpline.',
                        style: AppTheme.body(
                          12.5,
                          color: Palette.inkSoft,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: MochiButton(
                          label: 'Find a helpline',
                          icon: Icons.open_in_new_rounded,
                          compact: true,
                          primary: false,
                          onTap: () => launchUrl(
                            Uri.parse('https://findahelpline.com'),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  title: 'Data',
                  caption: 'Everything lives on this device, unless you turn on cloud brain.',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            size: 18,
                            color: Palette.pinkDeep,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${app.meals.length} snacks · ${app.messages.length} messages saved',
                              style: AppTheme.body(12, color: Palette.inkSoft),
                            ),
                          ),
                        ],
                      ),
                      const SoftDivider(),
                      SizedBox(
                        width: double.infinity,
                        child: MochiButton(
                          label: 'Start over completely',
                          icon: Icons.restart_alt_rounded,
                          primary: false,
                          onTap: () => _confirmReset(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mochi the Slime · v1.0.0\nMade with Flutter. Photos are examined locally.',
                        textAlign: TextAlign.center,
                        style: AppTheme.label(10.5, color: Palette.inkFaint),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text('Start over?', style: AppTheme.display(20)),
        content: Text(
          'This will erase Mochi’s memories, your Snackbook, chat history and settings. '
          'Mochi will be a brand new slime again. This cannot be undone.',
          style: AppTheme.body(13, color: Palette.inkSoft, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Mochi'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Erase everything',
              style: TextStyle(color: Palette.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.app.resetEverything();
      if (!context.mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}

class _Card extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget child;

  const _Card({required this.title, this.caption, required this.child});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title: title, caption: caption),
          child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  const _Field({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.label(
            10.5,
            color: Palette.inkFaint,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          onSubmitted: onSubmitted,
          style: AppTheme.body(13.5),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTheme.body(13, color: Palette.inkFaint),
            filled: true,
            fillColor: Palette.cream.withValues(alpha: .7),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 12,
            ),
            suffixIcon: suffix,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Palette.ink.withValues(alpha: .08)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Palette.ink.withValues(alpha: .08)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Palette.mint, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String caption;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _Toggle({
    required this.icon,
    required this.title,
    required this.caption,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Palette.mint.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: Palette.mintDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.label(
                    13,
                    color: Palette.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                Text(
                  caption,
                  style: AppTheme.label(10.5, color: Palette.inkFaint),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Palette.mintDeep,
            activeTrackColor: Palette.mint.withValues(alpha: .35),
          ),
        ],
      ),
    );
  }
}

class _SkinTile extends StatelessWidget {
  final SlimeSkin skin;
  final bool selected;
  final bool unlocked;
  final double bond;
  final VoidCallback onTap;

  const _SkinTile({
    required this.skin,
    required this.selected,
    required this.unlocked,
    required this.bond,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected
                ? skin.mid.withValues(alpha: .16)
                : Palette.cream.withValues(alpha: .45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? skin.deep.withValues(alpha: .35)
                  : Colors.white.withValues(alpha: .7),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-.4, -.5),
                    colors: [skin.light, skin.mid, skin.deep],
                  ),
                  border: Border.all(color: Colors.white, width: 1.3),
                ),
                child: unlocked
                    ? null
                    : const Icon(
                        Icons.lock_rounded,
                        size: 15,
                        color: Colors.white70,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          skin.name,
                          style: AppTheme.label(
                            13,
                            color: Palette.ink,
                            weight: FontWeight.w600,
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: Palette.mintDeep,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      unlocked
                          ? 'Ready to wear'
                          : 'Needs ${skin.bondRequired} bond · now ${bond.round()}',
                      style: AppTheme.label(10.5, color: Palette.inkFaint),
                    ),
                  ],
                ),
              ),
              if (!unlocked)
                SizedBox(
                  width: 54,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: (bond / skin.bondRequired).clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: skin.mid.withValues(alpha: .14),
                      color: skin.mid,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
