import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/assessment_session.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/data/spl_hl/spl_participant_repository.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

enum DeveloperParticipantScope { assessment, splHl }

class DeveloperParticipantsPage extends StatefulWidget {
  const DeveloperParticipantsPage({super.key, required this.scope});

  final DeveloperParticipantScope scope;

  @override
  State<DeveloperParticipantsPage> createState() =>
      _DeveloperParticipantsPageState();
}

class _DeveloperParticipantsPageState extends State<DeveloperParticipantsPage> {
  final _searchController = TextEditingController();
  List<ParticipantProfile>? _profiles;
  bool _busy = false;
  String? _error;

  bool get _isSpl => widget.scope == DeveloperParticipantScope.splHl;
  String get _title =>
      _isSpl ? 'SPL–HL Participants' : 'Assessment Participants';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DeveloperParticipantsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope) {
      _searchController.clear();
      _profiles = null;
      _error = null;
      _load();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<ParticipantProfile>> _readProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    return _isSpl
        ? SplParticipantRepository(prefs).load()
        : ParticipantRepository(prefs).load();
  }

  Future<void> _saveProfile(ParticipantProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    if (_isSpl) {
      await SplParticipantRepository(prefs).save(profile);
    } else {
      await ParticipantRepository(prefs).save(profile);
      if (AssessmentSession.participant.value?.id == profile.id) {
        AssessmentSession.participant.value = profile;
      }
    }
  }

  Future<void> _deleteProfile(String id) async {
    final prefs = await SharedPreferences.getInstance();
    if (_isSpl) {
      await SplParticipantRepository(prefs).delete(id);
    } else {
      await ParticipantRepository(prefs).delete(id);
    }
  }

  Future<void> _load() async {
    try {
      final profiles = await _readProfiles();
      if (mounted) {
        setState(() {
          _profiles = profiles;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to load saved participants. Retry before making changes.',
        );
      }
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _addOrEdit([ParticipantProfile? existing]) async {
    if (_busy) return;
    final result = await showDialog<ParticipantProfile>(
      context: context,
      builder: (_) => _ParticipantFormDialog(
        existing: existing,
        isSpl: _isSpl,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _saveProfile(result);
      await _load();
      _showSnack(
        existing == null ? 'Participant added.' : 'Participant updated.',
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to save participant details. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete(ParticipantProfile profile) async {
    if (_busy) return;
    final isActive =
        !_isSpl && AssessmentSession.participant.value?.id == profile.id;
    if (isActive) {
      setState(
        () => _error =
            'Cannot delete the currently active assessment participant. Switch participants first.',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        tone: ClinicalDialogTone.danger,
        icon: Icons.delete_outline_rounded,
        title: 'Delete participant profile?',
        subtitle:
            '${profile.name} (${profile.age} yrs · ${profile.gender.label})\n\n'
            'This removes the profile from the ${_isSpl ? 'SPL–HL' : 'assessment'} participant list. Previously saved test results are kept.',
        actions: [
          ClinicalDialogButton.secondary(
            context: dialogContext,
            label: 'Cancel',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Delete',
            tone: ClinicalDialogTone.danger,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _deleteProfile(profile.id);
      await _load();
      _showSnack('Participant deleted.');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to delete participant profile. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openActions(ParticipantProfile profile) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit details'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(sheetContext).colorScheme.error,
              ),
              title: Text(
                'Delete profile',
                style: TextStyle(
                  color: Theme.of(sheetContext).colorScheme.error,
                ),
              ),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || _busy) return;
    if (action == 'edit') {
      await _addOrEdit(profile);
    } else if (action == 'delete') {
      await _confirmDelete(profile);
    }
  }

  Widget _buildEmptyCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final accent = _isSpl ? clinical.fsMode : clinical.standardMode;
    final container = _isSpl
        ? clinical.fsModeContainer
        : clinical.standardModeContainer;
    return AccentCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: container,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: Icon(
              _isSpl ? Icons.science_outlined : Icons.people_outline_rounded,
              size: 30,
              color: accent,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isSpl
                ? 'No SPL–HL participants yet'
                : 'No assessment participants yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isSpl
                ? 'Participants registered during SPL–HL test setup or added here are kept separate from regular app participants.'
                : 'Participants registered during regular app setup or added here are kept separate from SPL–HL research participants.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          GradientActionButton(
            enabled: !_busy,
            label: 'Add participant',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => _addOrEdit(),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    ParticipantProfile profile,
  ) {
    final isActive =
        !_isSpl && AssessmentSession.participant.value?.id == profile.id;

    return AccentCard(
      accentGradient: isActive ? clinical.brandGradient : null,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _busy ? null : () => _addOrEdit(profile),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InitialsAvatar(name: profile.name, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  profile.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isActive) ...[
                                const SizedBox(width: 8),
                                StatusTag(
                                  label: 'Active',
                                  bg: clinical.standardModeContainer,
                                  fg: clinical.onStandardModeContainer,
                                ),
                              ],
                            ],
                          ),
                          if (profile.createdAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Registered ${recordTime(profile.createdAt)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Participant actions',
                      onPressed: _busy ? null : () => _openActions(profile),
                      icon: const Icon(Icons.tune_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MetaTag(
                      icon: Icons.wc_rounded,
                      label: profile.gender.label,
                    ),
                    MetaTag(
                      icon: Icons.cake_outlined,
                      label: '${profile.age} yrs',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final accent = _isSpl ? clinical.fsMode : clinical.standardMode;
    final container = _isSpl
        ? clinical.fsModeContainer
        : clinical.standardModeContainer;
    final onContainer = _isSpl
        ? clinical.onFsModeContainer
        : clinical.onStandardModeContainer;

    final query = _searchController.text.trim().toLowerCase();
    final all = _profiles ?? const <ParticipantProfile>[];
    final filtered = query.isEmpty
        ? all
        : all.where((p) {
            final hay = '${p.name} ${p.age} ${p.gender.label}'.toLowerCase();
            return hay.contains(query);
          }).toList();

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: const CircleBackButton(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: 'Add participant',
              onPressed: _busy || _profiles == null ? null : () => _addOrEdit(),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (_error != null) ...[
                  CalibrationErrorBanner(
                    message: _error!,
                    onDismiss: () => setState(() => _error = null),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_profiles == null && _error == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (all.isEmpty)
                  _buildEmptyCard(theme, scheme, clinical)
                else ...[
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: 'Search by name, age, or gender...',
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SectionHeader(
                        title: _isSpl
                            ? 'SPL–HL PROFILES'
                            : 'ASSESSMENT PROFILES',
                        accentColor: accent,
                      ),
                      StatusTag(
                        label: '${all.length} saved',
                        bg: container,
                        fg: onContainer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    AccentCard(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No participants match "$query".',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    for (final profile in filtered) ...[
                      _buildProfileCard(theme, scheme, clinical, profile),
                      const SizedBox(height: 10),
                    ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticipantFormDialog extends StatefulWidget {
  const _ParticipantFormDialog({required this.isSpl, this.existing});

  final bool isSpl;
  final ParticipantProfile? existing;

  @override
  State<_ParticipantFormDialog> createState() => _ParticipantFormDialogState();
}

class _ParticipantFormDialogState extends State<_ParticipantFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _age = TextEditingController(
    text: widget.existing == null ? '' : '${widget.existing!.age}',
  );
  late ParticipantGender? _gender = widget.existing?.gender;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    super.dispose();
  }

  void _submit() {
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty || _gender == null) return;
    final now = DateTime.now().toUtc();
    final existing = widget.existing;
    final profile = ParticipantProfile(
      id: existing?.id ?? ParticipantProfile.newId(),
      name: _name.text,
      gender: _gender!,
      age: int.parse(_age.text),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    Navigator.pop(context, profile);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final tone = widget.isSpl
        ? ClinicalDialogTone.secondary
        : ClinicalDialogTone.primary;

    return ClinicalDialog(
      icon: isEdit ? Icons.edit_outlined : Icons.person_add_alt_1_rounded,
      tone: tone,
      showCloseButton: true,
      title: isEdit ? 'Edit participant' : 'Add participant',
      subtitle: widget.isSpl
          ? 'SPL–HL research participant profile'
          : 'Regular assessment participant profile',
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.badge_outlined),
                labelText: 'Full name',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter a name.' : null,
            ),
            const SizedBox(height: 14),
            ClinicalDropdownFormField<ParticipantGender>(
              enableSearch: false,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              items: ParticipantGender.values,
              value: _gender,
              labelText: 'Gender',
              placeholderTitle: 'Gender',
              placeholderIcon: Icons.wc_rounded,
              sheetTitle: 'Select Gender',
              titleBuilder: (g) => g.label,
              onChanged: (v) => setState(() => _gender = v),
              validator: (v) => v == null ? 'Select a gender.' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _age,
              autovalidateMode: AutovalidateMode.onUserInteraction,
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
      actions: [
        ClinicalDialogButton.secondary(
          context: context,
          label: 'Cancel',
          onPressed: () => Navigator.pop(context),
        ),
        ClinicalDialogButton.primary(
          context: context,
          label: isEdit ? 'Save' : 'Add',
          tone: tone,
          onPressed: _submit,
        ),
      ],
    );
  }
}
