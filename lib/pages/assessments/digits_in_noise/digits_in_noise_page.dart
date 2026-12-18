import 'dart:async';

import 'package:mobile_hearing_app/widgets/assessments/listening_layout.dart';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/widgets/assessments/din_keypad.dart';
import 'package:mobile_hearing_app/widgets/assessments/practice_tour_button.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

/// Silent walkthrough of the response controls. No assessment or scoring.
class DigitsInNoisePage extends StatefulWidget {
  const DigitsInNoisePage({super.key});

  @override
  State<DigitsInNoisePage> createState() => _DigitsInNoisePageState();
}

class _DigitsInNoisePageState extends State<DigitsInNoisePage> {
  // The first example is for practice. These are visual prompts only.
  static const _examples = [
    ['Four', 'Zero', 'Seven'],
    ['Two', 'Nine', 'Five'],
    ['Zero', 'Six', 'Three'],
    ['Eight', 'One', 'Four'],
  ];
  final _scroll = ScrollController();
  final _sampleKey = GlobalKey();
  final _keypadKey = GlobalKey();
  final _startKey = GlobalKey();
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  int _round = 0;
  int _shown = 0;
  int _alternate = 0;
  List<String> get _digits {
    final example = _examples[_round];
    return [...example.skip(_alternate), ...example.take(_alternate)];
  }

  String _answer = '';

  bool get _practice => _round == 0;
  bool get _playing => _timer != null;
  bool get _ready => _shown == 3 && !_playing;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _stop);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _play() {
    if (_playing || (!_practice && _ready)) return;
    setState(() {
      _shown = 1;
      _timer = Timer.periodic(const Duration(milliseconds: 750), (timer) {
        setState(() {
          if (_shown < 3) {
            _shown++;
          } else {
            timer.cancel();
            _timer = null;
          }
        });
      });
    });
  }

  void _stop() {
    if (!_playing) return;
    setState(() {
      _timer?.cancel();
      _timer = null;
      _shown = 0;
    });
  }

  void _changeAnswer(String digits) {
    setState(() => _answer = digits);
    if (digits.length == 3 && _scroll.position.extentAfter > 0) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _submit() async {
    if (!_ready || _answer.length != 3) return;
    if (_round < _examples.length - 1) {
      _scroll.jumpTo(0);
      _answer = '';
      _shown = 0;
      _alternate = 0;
      _round++;
      _play();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        icon: Icons.check_circle_outline_rounded,
        title: 'Preview complete',
        subtitle: 'You’ve tried the DIN keypad. No hearing score was calculated and no answers were saved.',
        actions: [
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Back to Home',
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final layout = ListeningLayout.of(context);
    final compact = layout.compact;
    final prompt = _ready
        ? 'Enter your answer'
        : _shown == 0
        ? '— · — · —'
        : _digits.take(_shown).join(' · ');

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 64,
        leading: CircleBackButton(
          tooltip: _practice ? 'Close practice' : 'Close preview',
        ),
        title: Text(
          'Digits-in-Noise',
          style: TextStyle(
            fontSize: layout.titleSize,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              controller: _scroll,
              padding: layout.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (_practice)
                              StatusTag(
                                label: 'Practice Mode',
                                icon: Icons.headphones_rounded,
                                bg: palette.standardModeContainer,
                                fg: palette.onStandardModeContainer,
                              ),
                            StatusTag(
                              label: 'Silent preview',
                              icon: Icons.volume_off_rounded,
                              bg: scheme.secondaryContainer,
                              fg: scheme.onSecondaryContainer,
                            ),
                          ],
                        ),
                      ),
                      if (_practice) ...[
                        PracticeTourButton(
                          onClose: () {
                            if (_scroll.hasClients) _scroll.jumpTo(0);
                          },
                          steps: [
                            PracticeTourStep(
                              target: _sampleKey,
                              showBelow: true,
                              icon: Icons.play_circle_outline_rounded,
                              title: 'Play a sample',
                              description: 'This is practice. You can replay the silent sample as often as you like.',
                            ),
                            PracticeTourStep(
                              target: _keypadKey,
                              icon: Icons.dialpad_rounded,
                              title: 'Enter three digits',
                              description: 'Wait until all three digits disappear. Then enter them in order. Use backspace or Clear to correct your answer.',
                            ),
                            PracticeTourStep(
                              target: _startKey,
                              icon: Icons.arrow_forward_rounded,
                              title: 'Start the preview',
                              description: 'Fill all three boxes, then tap Start Test Preview. Each set appears only once. Enter the digits and tap Submit. No answers are saved.',
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  if (_practice) ...[
                    SizedBox(height: layout.gap),
                    const OnePlayNotice(din: true),
                  ],
                  SizedBox(height: layout.gap),
                  AccentCard(
                    accentGradient: palette.brandGradient,
                    padding: EdgeInsets.all(compact ? 12 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            TonePlaybackEmblem(
                              size: compact ? 40 : 56,
                              playing: _playing,
                              highlighted: _ready,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                prompt,
                                semanticsLabel: prompt.replaceAll(' · ', ', '),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TonePlaybackButton(
                          key: _sampleKey,
                          playing: _playing,
                          enabled: _practice || !_ready,
                          playLabel: !_practice && _ready
                              ? 'Digits played'
                              : _ready
                              ? 'Replay digits'
                              : _practice
                              ? 'Play sample'
                              : _alternate != 0
                              ? 'New example'
                              : 'Play digits',
                          playIcon: !_practice && _ready
                              ? Icons.check_rounded
                              : _ready
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded,
                          stopLabel: 'Stop',
                          onPlay: _play,
                          onStop: () {
                            // A manual stop abandons the example. System interruptions
                            // can restart an incomplete sequence in the same order.
                            if (!_practice) _alternate = (_alternate + 1) % 3;
                            _stop();
                          },
                        ),
                        Divider(
                          height: compact ? 12 : 26,
                          color: scheme.outlineVariant,
                        ),
                        Text(
                          'Enter the three digits in order',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DinKeypad(
                          key: compact ? null : _keypadKey,
                          boxesKey: compact ? _keypadKey : null,
                          digits: _answer,
                          enabled: _ready,
                          onChanged: _changeAnswer,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: layout.gap),
                  GradientActionButton(
                    key: _startKey,
                    enabled: _ready && _answer.length == 3,
                    label: _practice ? 'Start Test Preview' : 'Submit',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
