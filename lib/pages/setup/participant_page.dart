import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/assessment_session.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';
import 'package:mobile_hearing_app/data/storage/storage_manager.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/setup/environment_noise_check_page.dart';
import 'package:mobile_hearing_app/pages/setup/headphone_setup_page.dart';
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class ParticipantPage extends StatefulWidget {
  const ParticipantPage({super.key, this.editing = false});
  final bool editing;

  @override
  State<ParticipantPage> createState() => _ParticipantPageState();
}

class _ParticipantPageState extends State<ParticipantPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _repository = ParticipantRepository(StorageManager.prefs);
  List<ParticipantProfile> _profiles = [];
  ParticipantProfile? _selected;
  ParticipantGender? _gender;
  bool _loading = true, _saving = false;
  String? _error;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.editing) {
      _selected = AssessmentSession.participant.value;
      _name.text = _selected?.name ?? '';
      _age.text = '${_selected?.age ?? ''}';
      _gender = _selected?.gender;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final profiles = await _repository.load();
      if (mounted) {
        setState(() {
          _profiles = profiles;
          _loading = false;
          _error = null;
          _loadFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Unable to load profiles. Please retry.';
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _continue() async {
    if (_saving || _loadFailed) return;
    final useSaved = _selected != null && !widget.editing;
    if (!useSaved) {
      final invalid = _form.currentState!.validateGranularly();
      if (invalid.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Scrollable.ensureVisible(
              invalid.first.context,
              duration: const Duration(milliseconds: 200),
              alignment: .3,
            );
          }
        });
        return;
      }
      if (_gender == null) return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now().toUtc();
      final participant = useSaved
          ? _selected!
          : ParticipantProfile(
              id: _selected?.id ?? ParticipantProfile.newId(),
              name: _name.text,
              gender: _gender!,
              age: int.parse(_age.text),
              createdAt: _selected == null ? now : _selected!.createdAt,
              updatedAt: now,
            );
      final simulation = widget.editing
          ? AssessmentSession.simulation
          : DeveloperSettings.simulation.value;
      if (!useSaved && !simulation) await _repository.save(participant);
      if (!mounted) return;
      if (widget.editing) {
        AssessmentSession.participant.value = participant;
        Navigator.pop(context);
      } else {
        final reuseSetup = AssessmentSession.hasSetup;
        final previousParticipant = AssessmentSession.participant.value;
        final previousReady = AssessmentSession.ready;
        final previousSimulation = AssessmentSession.simulation;
        AssessmentSession.select(participant);
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => reuseSetup
                ? const HeadphoneSetupPage(volumeOnly: true)
                : NoiseCheckScreen(
                    mode: TestMode.standard,
                    participant: participant,
                    setup: true,
                    simulation: AssessmentSession.simulation,
                    assessmentBuilder: (_) => const HeadphoneSetupPage(),
                  ),
          ),
        );
        if (mounted && reuseSetup && !AssessmentSession.ready) {
          AssessmentSession.participant.value = previousParticipant;
          AssessmentSession.ready = previousReady;
          AssessmentSession.simulation = previousSimulation;
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to save profile. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final readOnly = _selected != null && !widget.editing;
    final canSubmit = !_loading && !_saving;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: const CircleBackButton(),
        title: Text(
          widget.editing
              ? 'Edit profile'
              : AssessmentSession.hasSetup
              ? 'Change participant'
              : 'Setup',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (!widget.editing && DeveloperSettings.simulation.value)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: () {
                  final p = ParticipantProfile(
                    id: 'simulation-example',
                    name: 'Example participant',
                    gender: ParticipantGender.other,
                    age: 25,
                  );
                  AssessmentSession.select(p);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NoiseCheckScreen(
                        mode: TestMode.standard,
                        participant: p,
                        setup: true,
                        simulation: true,
                        assessmentBuilder: (_) => const HeadphoneSetupPage(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                label: const Text('Skip'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                if (!widget.editing) ...[
                  SetupProgress(
                    step: 1,
                    totalSteps: AssessmentSession.hasSetup ? 2 : 4,
                    label: 'Participant Selection',
                  ),
                  const SizedBox(height: 16),
                ],

                if (DeveloperSettings.simulation.value) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: clinical.simulationBanner,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.science_outlined,
                          size: 18,
                          color: clinical.onSimulationBanner,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Simulation mode — profile changes will not be saved.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: clinical.onSimulationBanner,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (_loading) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(),
                  ),
                  const SizedBox(height: 16),
                ],

                if (widget.editing) ...[
                  AccentCard(
                    accentGradient: clinical.brandGradient,
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: clinical.standardModeContainer,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: clinical.standardMode.withValues(
                                alpha: 0.16,
                              ),
                            ),
                          ),
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: clinical.standardMode,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Update profile',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Edit name, gender, or age for this record.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.38,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Participant Selector (Search ON)
                if (!_loading && !widget.editing) ...[
                  SectionHeader(
                    title: 'PROFILE SELECTION',
                    accentColor: clinical.standardMode,
                  ),
                  const SizedBox(height: 10),
                  AccentCard(
                    padding: const EdgeInsets.all(16),
                    child: ClinicalDropdown<ParticipantProfile>(
                      enableSearch: true,
                      items: _profiles,
                      selected: _selected,
                      itemEquals: (a, b) => a.id == b.id,
                      titleBuilder: (p) => p.name,
                      subtitleBuilder: (p) =>
                          '${p.age} yrs · ${p.gender.label}',
                      searchTokensBuilder: (p) =>
                          '${p.name} ${p.age} ${p.gender.label}',
                      leadingBuilder: (context, p, isSelected) => Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: clinical.standardModeContainer,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _initials(p.name),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: clinical.onStandardModeContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      placeholderTitle: 'Create new participant',
                      placeholderSubtitle: _profiles.isEmpty
                          ? 'Enter new participant details below'
                          : 'Tap to search ${_profiles.length} saved profiles',
                      placeholderIcon: Icons.person_add_alt_1_rounded,
                      sheetTitle: 'Select Participant',
                      searchHint: 'Search by name, age, or gender...',
                      itemsHeader: 'SAVED PARTICIPANTS',
                      pinnedAction: DropdownPinnedAction(
                        title: 'Create new participant',
                        subtitle: 'Register a new person for this assessment',
                        icon: Icons.person_add_alt_1_rounded,
                        isSelected: _selected == null,
                      ),
                      allowClear: true,
                      clearTooltip: 'Switch to new participant',
                      enabled: !_saving,
                      onChanged: (profile) =>
                          setState(() => _selected = profile),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Read-only Selected Profile Summary OR New/Edit Form Card
                if (_loadFailed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextButton(
                      onPressed: _load,
                      child: Text(
                        'Unable to load profiles. Tap to retry.',
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ),
                SectionHeader(
                  title: readOnly ? 'SELECTED PROFILE' : 'PARTICIPANT DETAILS',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 10),

                if (readOnly)
                  AccentCard(
                    accentGradient: clinical.brandGradient,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                gradient: clinical.brandGradient,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _initials(_selected!.name),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selected!.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.fade,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      StatusTag(
                                        label: _selected!.gender.label,
                                        bg: clinical.standardModeContainer,
                                        fg: clinical.onStandardModeContainer,
                                      ),
                                      StatusTag(
                                        label: 'Age ${_selected!.age}',
                                        bg: scheme.secondaryContainer,
                                        fg: scheme.onSecondaryContainer,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                            height: 1,
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Registered: ${recordTime(_selected!.createdAt)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'You can edit these details in Profile after setup.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  AccentCard(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _name,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.badge_outlined),
                              labelText: 'Full name',
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter a name.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          ClinicalDropdownFormField<ParticipantGender>(
                            enableSearch: false,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            items: ParticipantGender.values,
                            value: _gender,
                            labelText: 'Gender',
                            placeholderTitle: 'Gender',
                            placeholderIcon: Icons.wc_rounded,
                            sheetTitle: 'Select Gender',
                            titleBuilder: (g) => g.label,
                            enabled: !_saving,
                            onChanged: (v) => setState(() => _gender = v),
                            validator: (v) =>
                                v == null ? 'Select a gender.' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _age,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.cake_outlined),
                              labelText: 'Age (years)',
                            ),
                            validator: (v) {
                              final age = int.tryParse(v ?? '');
                              return age == null || age < 0 || age > 130
                                  ? 'Enter an age from 0 to 130.'
                                  : null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 26),

                if (_error != null && !_loadFailed) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: scheme.error),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _error!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _loadFailed ? _load : _continue,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                GradientActionButton(
                  enabled: canSubmit,
                  loading: _saving,
                  label: _saving
                      ? 'Saving...'
                      : widget.editing
                      ? 'Save profile'
                      : 'Continue',
                  icon: widget.editing
                      ? Icons.check_rounded
                      : Icons.arrow_forward_rounded,
                  onPressed: _continue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
