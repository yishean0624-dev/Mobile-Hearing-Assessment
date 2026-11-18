import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:mobile_hearing_app/core/storage/storage_manager.dart';
import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/domain/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/take_assessment/shared/environment_noise_check_page.dart';

class ParticipantDetailsScreen extends StatefulWidget {
  const ParticipantDetailsScreen({
    super.key,
    required this.mode,
    this.repository,
    this.nextScreenBuilder,
    this.simulation = false,
  });

  final TestMode mode;
  final bool simulation;
  final ParticipantRepository? repository;
  final Widget Function(BuildContext, ParticipantProfile)? nextScreenBuilder;

  @override
  State<ParticipantDetailsScreen> createState() =>
      _ParticipantDetailsScreenState();
}

class _ParticipantDetailsScreenState extends State<ParticipantDetailsScreen> {
  var _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  late final ParticipantRepository _repository;
  List<ParticipantProfile> _profiles = [];
  ParticipantGender? _gender;
  String _selectedId = '';
  bool _loading = true, _saving = false, _genderRequired = false;
  String? _error;
  String? _ageInputError;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? ParticipantRepository(StorageManager.prefs);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profiles = await _repository.load();
      if (!mounted) return;
      setState(() {
        _profiles = profiles;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to load saved details. Please retry.');
      }
    }
  }

  void _select(String? id) {
    if (_saving) return;
    final selected = id == null || id.isEmpty
        ? null
        : _profiles.firstWhere((profile) => profile.id == id);
    setState(() {
      _form = GlobalKey<FormState>();
      _selectedId = selected?.id ?? '';
      _name.text = selected?.name ?? '';
      _age.text = selected == null ? '' : '${selected.age}';
      _ageInputError = null;
      _gender = selected?.gender;
      _genderRequired = false;
      _error = null;
    });
  }

  Future<void> _chooseParticipant() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Text(
                  'Saved participants',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _profiles.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final profile = _profiles[index];
                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(profile.name),
                      subtitle: Text(
                        '${profile.gender.label} · Age ${profile.age}',
                      ),
                      trailing: profile.id == _selectedId
                          ? const Icon(Icons.check_circle)
                          : const Icon(Icons.chevron_right),
                      selected: profile.id == _selectedId,
                      onTap: () => Navigator.pop(sheetContext, profile.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && id != null) _select(id);
  }

  Future<void> _continue() async {
    if (_saving || _loading) return;
    final valid = _form.currentState!.validate();
    setState(() => _genderRequired = _gender == null);
    if (!valid || _gender == null) return;
    final participant = ParticipantProfile(
      id: _selectedId.isEmpty ? ParticipantProfile.newId() : _selectedId,
      name: _name.text,
      gender: _gender!,
      age: int.parse(_age.text.trim()),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (!widget.simulation) await _repository.save(participant);
      if (!mounted) return;
      setState(() {
        _profiles = [
          participant,
          ..._profiles.where((p) => p.id != participant.id),
        ];
        _selectedId = participant.id;
      });
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              widget.nextScreenBuilder?.call(context, participant) ??
              NoiseCheckScreen(
                mode: widget.mode,
                participant: participant,
                simulation: widget.simulation,
              ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to save details. Please try again.');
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

  @override
  Widget build(BuildContext context) {
    final modeName = widget.mode == TestMode.standard
        ? 'Standard Audiometry'
        : 'FS Test Battery';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Participant details'),
        actions: [
          if (widget.simulation)
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      NoiseCheckScreen(mode: widget.mode, simulation: true),
                ),
              ),
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.simulation)
                  const Text('Simulation — details will not be saved.'),
                Text(modeName, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Choose saved details or enter a new participant before starting.',
                ),
                const SizedBox(height: 24),
                if (_loading && _error == null) const LinearProgressIndicator(),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  if (_loading)
                    TextButton(
                      onPressed: _load,
                      child: const Text('Retry loading details'),
                    ),
                  const SizedBox(height: 16),
                ],
                if (!_loading) ...[
                  if (_selectedId.isNotEmpty)
                    Card.filled(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(
                          _profiles.firstWhere((p) => p.id == _selectedId).name,
                        ),
                        subtitle: const Text(
                          'Saved participant · Review details below',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  if (_profiles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _chooseParticipant,
                      icon: const Icon(Icons.people_outline),
                      label: Text(
                        _selectedId.isEmpty
                            ? 'Choose saved participant'
                            : 'Change participant',
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                    if (_selectedId.isNotEmpty)
                      TextButton.icon(
                        onPressed: _saving ? null : () => _select(''),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Enter new details'),
                      ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('No saved participants yet.'),
                    ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  const Text('Gender'),
                  const SizedBox(height: 8),
                  SegmentedButton<ParticipantGender>(
                    segments: [
                      for (final gender in ParticipantGender.values)
                        ButtonSegment(value: gender, label: Text(gender.label)),
                    ],
                    selected: _gender == null ? {} : {_gender!},
                    emptySelectionAllowed: true,
                    showSelectedIcon: false,
                    onSelectionChanged: _saving
                        ? null
                        : (selection) => setState(() {
                            _gender = selection.firstOrNull;
                            _genderRequired = _gender == null;
                          }),
                  ),
                  if (_genderRequired)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Select a gender.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _age,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      TextInputFormatter.withFunction((previous, proposed) {
                        final value = int.tryParse(proposed.text);
                        final error = proposed.text.length > 3
                            ? 'Age must be no more than 3 digits.'
                            : proposed.text.isNotEmpty &&
                                  (value == null ||
                                      value > ParticipantProfile.maxAge)
                            ? 'Age must be from 0 to ${ParticipantProfile.maxAge} years.'
                            : null;
                        setState(() => _ageInputError = error);
                        return error == null ? proposed : previous;
                      }),
                    ],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      labelText: 'Age (years)',
                      errorText: _ageInputError,
                      border: const OutlineInputBorder(),
                      errorBorder: const OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.red),
                      ),
                      focusedErrorBorder: const OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.red, width: 2),
                      ),
                    ),
                    validator: (value) {
                      if ((value?.length ?? 0) > 3) {
                        return 'Age must be no more than 3 digits.';
                      }
                      final age = int.tryParse(value?.trim() ?? '');
                      return age == null ||
                              age < 0 ||
                              age > ParticipantProfile.maxAge
                          ? 'Enter an age from 0 to ${ParticipantProfile.maxAge} years.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _selectedId.isEmpty
                        ? 'Details are saved on this device for future assessments.'
                        : 'Review the age and details. Changes update this saved profile; earlier results keep their original details.',
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _saving ? null : _continue,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.arrow_forward),
                    label: Text(_saving ? 'Saving...' : 'Save and continue'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
