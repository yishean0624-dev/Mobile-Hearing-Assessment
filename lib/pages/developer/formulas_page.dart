import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/widgets/developer/assessment_formulas.dart';
import 'package:mobile_hearing_app/data/spl_hl/hearing_level_storage.dart';
import 'package:mobile_hearing_app/logic/spl_hl/hearing_level.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class FormulasPage extends StatefulWidget {
  const FormulasPage({super.key});
  @override
  State<FormulasPage> createState() => _FormulasPageState();
}

class _FormulasPageState extends State<FormulasPage> {
  final _scroll = ScrollController();
  HearingLevel? _table;
  int _hz = 1000;
  String _input = '50';
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final table = await HearingLevelStorage.load();
      if (mounted) setState(() => _table = table);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _edit(int hz) async {
    FocusScope.of(context).unfocus();
    final updated = await showDialog<HearingLevel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReferenceEditor(table: _table!, hz: hz),
    );
    if (updated != null && mounted) {
      setState(() {
        _table = updated;
        _hz = hz;
      });
      if (_scroll.hasClients) {
        await _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final table = _table;
    final spl = double.tryParse(_input.trim());
    final valid = spl != null && spl.isFinite;
    final heading = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w800,
    );
    final body = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.45,
    );
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 64,
          leading: const CircleBackButton(),
          title: const Text('Formulas'),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: TabBar(
                          indicator: BoxDecoration(
                            gradient: palette.brandGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerHeight: 0,
                          labelColor: Colors.white,
                          unselectedLabelColor:
                              theme.colorScheme.onSurfaceVariant,
                          labelStyle: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                          ),
                          onTap: (_) => FocusScope.of(context).unfocus(),
                          tabs: const [
                            Tab(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('SPL to HL'),
                              ),
                            ),
                            Tab(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Assessments'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          children: [
                            SectionHeader(
                              title: 'SPL TO HL CONVERSION',
                              accentColor: palette.standardMode,
                            ),
                            const SizedBox(height: 10),
                            if (table == null)
                              _failed
                                  ? TextButton(
                                      onPressed: _load,
                                      child: const Text(
                                        'Could not load references. Retry',
                                      ),
                                    )
                                  : const LinearProgressIndicator()
                            else ...[
                              AccentCard(
                                accentGradient: palette.brandGradient,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const FormulaEquation(
                                      r'\mathrm{dB\,HL}=\mathrm{dB\,SPL}-\mathrm{ETSPL}(f)',
                                      'Hearing level equals sound pressure level minus the reference at frequency f.',
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Subtract the reference for each ear at the selected frequency from the measured sound pressure level.',
                                      style: body,
                                    ),
                                    const SizedBox(height: 16),
                                    ClinicalDropdown<int>(
                                      items: HearingLevel.frequencies.toList(),
                                      selected: _hz,
                                      titleBuilder: (hz) => '$hz Hz',
                                      sheetTitle: 'Frequency',
                                      labelText: 'Frequency',
                                      showLeadingIcon: false,
                                      enableSearch: false,
                                      onChanged: (hz) {
                                        if (hz != null) {
                                          setState(() => _hz = hz);
                                        }
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      initialValue: _input,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                            signed: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: 'Measured sound level',
                                        suffixText: 'dB SPL',
                                        errorText: valid
                                            ? null
                                            : 'Enter a finite sound level.',
                                      ),
                                      onChanged: (v) =>
                                          setState(() => _input = v),
                                    ),
                                    const SizedBox(height: 14),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: palette.brandGradient,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          children: [
                                            for (final ear in [
                                              'Left',
                                              'Right',
                                            ]) ...[
                                              if (ear == 'Right')
                                                const Divider(
                                                  color: Colors.white38,
                                                  height: 24,
                                                ),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '$ear ear',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                  Flexible(
                                                    flex: 2,
                                                    child: Text(
                                                      valid
                                                          ? '${table.fromSpl(spl, _hz, ear)!.toStringAsFixed(2)} dB HL'
                                                          : '—',
                                                      textAlign: TextAlign.end,
                                                      style: heading?.copyWith(
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Preliminary research values only. Standard and FS results still use relative app levels.',
                                      style: body,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              SectionHeader(
                                title: 'REFERENCE VALUES',
                                accentColor: palette.standardMode,
                              ),
                              const SizedBox(height: 10),
                              AccentCard(
                                padding: EdgeInsets.zero,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          16,
                                          16,
                                          10,
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            'ETSPL by ear (dB SPL)',
                                            style: heading,
                                          ),
                                        ),
                                      ),
                                      _ReferenceRow(
                                        labels: const ['Hz', 'Left', 'Right'],
                                        selected: false,
                                      ),
                                      for (final hz in HearingLevel.frequencies)
                                        _ReferenceRow(
                                          labels: [
                                            '$hz',
                                            for (final ear in ['Left', 'Right'])
                                              table
                                                  .reference(hz, ear)!
                                                  .toStringAsFixed(2),
                                          ],
                                          selected: _hz == hz,
                                          onEdit: () => _edit(hz),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const AssessmentFormulas(),
                      ],
                    ),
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

class _ReferenceRow extends StatelessWidget {
  const _ReferenceRow({
    required this.labels,
    required this.selected,
    this.onEdit,
  });
  final List<String> labels;
  final bool selected;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    return Semantics(
      button: onEdit != null,
      label: onEdit != null ? 'Edit ${labels.first} Hz' : null,
      child: InkWell(
        onTap: onEdit,
        child: Ink(
          color: selected ? palette.standardModeContainer : null,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: onEdit == null ? 36 : 48),
            child: Row(
              children: [
                for (final label in labels)
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: selected || onEdit == null
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                SizedBox(
                  width: 20,
                  child: onEdit == null
                      ? null
                      : Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReferenceEditor extends StatefulWidget {
  const _ReferenceEditor({required this.table, required this.hz});
  final HearingLevel table;
  final int hz;
  @override
  State<_ReferenceEditor> createState() => _ReferenceEditorState();
}

class _ReferenceEditorState extends State<_ReferenceEditor> {
  final _form = GlobalKey<FormState>();
  final _values = <String, double>{};
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _saving = true;
      _failed = false;
    });
    Map<int, double> values(String ear) => {
      for (final hz in HearingLevel.frequencies)
        hz: hz == widget.hz ? _values[ear]! : widget.table.reference(hz, ear)!,
    };
    final next = HearingLevel(left: values('Left'), right: values('Right'));
    try {
      await HearingLevelStorage.save(next);
      if (mounted) Navigator.pop(context, next);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: ClinicalDialog(
      title: 'Edit ${widget.hz} Hz',
      icon: Icons.tune_rounded,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Form(
            key: _form,
            child: Column(
              children: [
                for (final ear in ['Left', 'Right'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      initialValue: widget.table
                          .reference(widget.hz, ear)!
                          .toString(),
                      enabled: !_saving,
                      decoration: InputDecoration(
                        labelText: '$ear ear',
                        suffixText: 'dB SPL',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (v) =>
                          double.tryParse(v?.trim() ?? '')?.isFinite == true
                          ? null
                          : 'Enter a finite number.',
                      onSaved: (v) => _values[ear] = double.parse(v!.trim()),
                    ),
                  ),
              ],
            ),
          ),
          if (_failed)
            Text(
              'Could not save these values. Try again.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        ClinicalDialogButton.secondary(
          context: context,
          label: 'Cancel',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        ClinicalDialogButton.primary(
          context: context,
          label: 'Save',
          onPressed: _saving ? null : _save,
        ),
      ],
    ),
  );
}
