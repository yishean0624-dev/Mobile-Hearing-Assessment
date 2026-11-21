import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/assessments/fs_test_battery/fs_test_battery.dart';
import 'package:mobile_hearing_app/pages/assessments/standard_audiometry/standard_audiometry_page.dart';
import 'package:mobile_hearing_app/services/audio/ambient/ambient_noise_service.dart';
import 'package:mobile_hearing_app/widgets/setup/ambient_noise_check_panel.dart';
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class NoiseCheckScreen extends StatefulWidget {
  final TestMode mode;
  final bool simulation;
  final ParticipantProfile? participant;
  final AmbientNoiseService? noiseService;
  final WidgetBuilder? assessmentBuilder;
  final bool setup;
  final Future<void> Function()? onComplete;
  final Widget? checkSummary;
  final bool showBackButton;

  const NoiseCheckScreen({
    super.key,
    required this.mode,
    this.participant,
    this.noiseService,
    this.assessmentBuilder,
    this.setup = false,
    this.onComplete,
    this.checkSummary,
    this.showBackButton = true,
    this.simulation = false,
  });

  @override
  State<NoiseCheckScreen> createState() => _NoiseCheckScreenState();
}

class _NoiseCheckScreenState extends State<NoiseCheckScreen> {
  final _panelKey = GlobalKey<AmbientNoiseCheckPanelState>();
  bool _loud = false;

  Widget _assessmentDestination({bool? simulation}) {
    final useSimulation = simulation ?? widget.simulation;
    return switch (widget.mode) {
      TestMode.standard => StandardAudiometryPage(
        participant: widget.participant,
        simulation: useSimulation,
      ),
      TestMode.fsTest => FrequencySelectivityPage(
        participant: widget.participant,
        simulation: useSimulation,
      ),
    };
  }

  Future<void> _handleComplete() async {
    if (!mounted) return;
    if (widget.onComplete != null) {
      await widget.onComplete!();
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: widget.assessmentBuilder ?? (_) => _assessmentDestination(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isStandard = widget.mode == TestMode.standard;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: widget.showBackButton ? 64 : null,
        leading: widget.showBackButton ? const CircleBackButton() : null,
        title: Text(
          widget.onComplete != null ? 'Ready to continue?' : 'Setup',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (widget.simulation)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: () async {
                  await _panelKey.currentState?.stop();
                  if (!context.mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder:
                          widget.assessmentBuilder ??
                          (_) => _assessmentDestination(simulation: true),
                    ),
                  );
                },
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                label: const Text('Skip'),
              ),
            ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: _loud
            ? scheme.errorContainer.withValues(alpha: 0.32)
            : scheme.surface,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  if (widget.checkSummary != null) widget.checkSummary!,
                  if (widget.setup) ...[
                    const SetupProgress(step: 2, label: 'Noise Check'),
                    const SizedBox(height: 16),
                  ],
                  if (widget.simulation) ...[
                    const SimulationBanner(message: 'Simulation mode active'),
                    const SizedBox(height: 16),
                  ],
                  SectionHeader(
                    title: widget.onComplete != null
                        ? 'RETURN CHECK · ROOM ACOUSTICS'
                        : widget.setup
                        ? 'ROOM ACOUSTICS'
                        : isStandard
                        ? 'STANDARD AUDIOMETRY · ROOM CHECK'
                        : 'FS TEST BATTERY · ROOM CHECK',
                    accentColor: isStandard
                        ? clinical.standardMode
                        : clinical.fsMode,
                  ),
                  const SizedBox(height: 10),
                  AmbientNoiseCheckPanel(
                    key: _panelKey,
                    noiseService: widget.noiseService,
                    completedMessage: widget.onComplete != null
                        ? 'Room noise checked. Confirming headphones and volume...'
                        : widget.setup
                        ? 'Room noise checked. Preparing headphone setup...'
                        : 'Noise check complete. Preparing assessment...',
                    onComplete: _handleComplete,
                    onLoudChanged: (loud) {
                      if (mounted) setState(() => _loud = loud);
                    },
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
