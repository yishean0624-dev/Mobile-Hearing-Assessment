import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class CalibrationHistoryRunCard extends StatelessWidget {
  const CalibrationHistoryRunCard({
    super.key,
    required this.run,
    required this.isDefault,
    required this.busy,
    required this.onToggleDefault,
    required this.onView,
    required this.onRestore,
    required this.onExport,
    required this.onDelete,
    required this.onRename,
    this.errorMessage,
    this.onDismissError,
  });
  final CalibrationRun run;
  final bool isDefault, busy;
  final ValueChanged<bool> onToggleDefault;
  final VoidCallback onView, onRestore, onExport, onDelete, onRename;
  final String? errorMessage;
  final VoidCallback? onDismissError;
  Future<void> _actions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename'),
              onTap: () => Navigator.pop(context, 'rename'),
            ),
            ListTile(
              leading: const Icon(Icons.restore_rounded),
              title: const Text('Restore'),
              onTap: () => Navigator.pop(context, 'restore'),
            ),
            ListTile(
              leading: const Icon(Icons.download_rounded),
              title: const Text('Export'),
              onTap: () => Navigator.pop(context, 'export'),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Delete',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || busy) return;
    switch (action) {
      case 'rename':
        onRename();
      case 'restore':
        onRestore();
      case 'export':
        onExport();
      case 'delete':
        onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final headphones = (run.equipment['Headphones and connection'] ?? '')
        .trim();
    final phone = (run.equipment['Phone model'] ?? '').trim();
    final complete = run.canBeDefault;
    final count = run.readings.length;
    return AccentCard(
      accentGradient: complete && isDefault ? clinical.brandGradient : null,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onView,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                run.name.isEmpty ? 'Calibration run' : run.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                recordTime(run.createdAt),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (complete)
                          Switch(
                            value: isDefault,
                            onChanged: busy ? null : onToggleDefault,
                          )
                        else
                          StatusTag(
                            label: 'Incomplete',
                            icon: Icons.pending_outlined,
                            bg: scheme.surfaceContainerLow,
                            fg: scheme.onSurfaceVariant,
                          ),
                        IconButton.filledTonal(
                          tooltip: 'Record actions',
                          onPressed: busy ? null : () => _actions(context),
                          icon: const Icon(Icons.tune_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GradientProgressBar(
                      value: count / run.totalCount,
                      height: 5,
                      gradient: clinical.brandGradient,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MetaTag(
                          icon: Icons.smartphone_rounded,
                          label: phone.isEmpty ? 'Phone not recorded' : phone,
                        ),
                        MetaTag(
                          icon: Icons.headphones_rounded,
                          label: headphones.isEmpty
                              ? 'Headphones not recorded'
                              : headphones,
                        ),
                        MetaTag(
                          icon: Icons.volume_up_rounded,
                          label:
                              '${(run.mediaVolume * 100).toStringAsFixed(2)}%',
                        ),
                        MetaTag(
                          icon: complete
                              ? Icons.check_circle_outline_rounded
                              : Icons.analytics_outlined,
                          label: complete
                              ? 'Completed'
                              : '$count/${run.totalCount}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: CalibrationErrorBanner(
                message: errorMessage!,
                onDismiss: onDismissError,
              ),
            ),
        ],
      ),
    );
  }
}

class CalibrationHistoryEmptyCard extends StatelessWidget {
  const CalibrationHistoryEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return AccentCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: clinical.standardModeContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: clinical.standardMode.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(
              Icons.history_rounded,
              size: 30,
              color: clinical.standardMode,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No saved calibration runs',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class CalibrationImportDialog extends StatefulWidget {
  const CalibrationImportDialog({
    super.key,
    required this.run,
    this.replacing = false,
  });
  final bool replacing;

  final CalibrationRun run;

  @override
  State<CalibrationImportDialog> createState() =>
      _CalibrationImportDialogState();
}

class _CalibrationImportDialogState extends State<CalibrationImportDialog> {
  late final _name = TextEditingController(text: widget.run.name);
  CalibrationRun get run => widget.run;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final headphones =
        run.equipment['Headphones and connection'] ?? 'Headphones not recorded';
    final phoneModel = run.equipment['Phone model'] ?? 'Phone not recorded';
    final volumePercent = (run.mediaVolume * 100).toStringAsFixed(2);

    return ClinicalDialog(
      icon: Icons.file_upload_outlined,
      showCloseButton: true,
      title: 'Import calibration?',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Name'),
            onChanged: (_) => setState(() {}),
          ),
          if (run.name.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'This file has no name. Enter one before importing.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 14),
          ClinicalDialogInfoCard(
            rows: [
              if (run.name.isNotEmpty)
                ClinicalDialogInfoRow(label: 'Name', value: run.name),
              ClinicalDialogInfoRow(label: 'Headphones', value: headphones),
              ClinicalDialogInfoRow(label: 'Phone model', value: phoneModel),
              ClinicalDialogInfoRow(
                label: 'Phone volume',
                value: '$volumePercent%',
                highlight: true,
              ),
              ClinicalDialogInfoRow(
                label: 'Readings',
                value: '${run.readings.length}/${run.totalCount}',
              ),
              ClinicalDialogInfoRow(
                label: 'Created',
                value: recordTime(run.createdAt),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.replacing
                ? 'Importing replaces the current calibration and draft on this device. Export them first if you need a copy.'
                : 'This will become the calibration on this device.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
      actions: [
        ClinicalDialogButton.secondary(
          context: context,
          label: 'Cancel',
          onPressed: () => Navigator.pop(context),
        ),
        ClinicalDialogButton.primary(
          context: context,
          label: 'Import',
          onPressed: _name.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _name.text.trim()),
        ),
      ],
    );
  }
}

enum _RecordEarFilter { all, left, right }

enum _RecordStimulusFilter { all, tone, masking }

class CalibrationRecordSheet extends StatefulWidget {
  const CalibrationRecordSheet({
    super.key,
    required this.run,
    required this.isDefault,
  });

  final CalibrationRun run;
  final bool isDefault;

  @override
  State<CalibrationRecordSheet> createState() => _CalibrationRecordSheetState();
}

class _CalibrationRecordSheetState extends State<CalibrationRecordSheet> {
  _RecordEarFilter _earFilter = _RecordEarFilter.all;
  _RecordStimulusFilter _stimulusFilter = _RecordStimulusFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final run = widget.run;

    final allKeys = run.currentFrequencyIndices;
    final stimulusKeys = allKeys.where((i) {
      return switch (_stimulusFilter) {
        _RecordStimulusFilter.all => true,
        _RecordStimulusFilter.tone => !run.layout.isMasking(i),
        _RecordStimulusFilter.masking => run.layout.isMasking(i),
      };
    }).toList();
    final filteredKeys = stimulusKeys.where((i) {
      return switch (_earFilter) {
        _RecordEarFilter.all => true,
        _RecordEarFilter.left => run.layout.ear(i) == 'Left',
        _RecordEarFilter.right => run.layout.ear(i) == 'Right',
      };
    }).toList();

    final equipmentEntries = run.equipment.entries
        .where((entry) => entry.value.trim().isNotEmpty)
        .toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Calibration record',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (widget.isDefault) ...[
                              const SizedBox(width: 8),
                              StatusTag(
                                label: 'Default',
                                icon: Icons.verified_rounded,
                                bg: scheme.primary,
                                fg: scheme.onPrimary,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          recordTime(run.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  DeveloperSectionHeader(
                    title: 'Setup Details',
                    accentColor: clinical.standardMode,
                  ),
                  const SizedBox(height: 10),
                  AccentCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (run.name.isNotEmpty)
                          _MetadataRow(label: 'Name', value: run.name),
                        _MetadataRow(
                          label: 'Phone media volume',
                          value:
                              '${(run.mediaVolume * 100).toStringAsFixed(2)}%',
                        ),
                        _MetadataRow(
                          label: 'Recorded points',
                          value: '${run.readings.length} / ${run.totalCount}',
                        ),
                        for (final entry in equipmentEntries)
                          _MetadataRow(
                            label: entry.key,
                            value: entry.value,
                            monospace: entry.key.toLowerCase().contains(
                              'identifier',
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DeveloperSectionHeader(
                        title: 'Measured Readings',
                        accentColor: clinical.fsMode,
                      ),
                      StatusTag(
                        label: '${run.readings.length}/${run.totalCount}',
                        bg: clinical.standardModeContainer,
                        fg: clinical.onStandardModeContainer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (allKeys.isNotEmpty &&
                      allKeys.length < run.readings.length)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Showing current frequencies only. Export includes all original readings.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  if (allKeys.isNotEmpty) ...[
                    if (run.readings.keys.any(run.layout.isMasking)) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text('All tests (${allKeys.length})'),
                            selected:
                                _stimulusFilter == _RecordStimulusFilter.all,
                            onSelected: (_) => setState(
                              () => _stimulusFilter = _RecordStimulusFilter.all,
                            ),
                          ),
                          ChoiceChip(
                            label: Text(
                              'Pure tone (${allKeys.where((i) => !run.layout.isMasking(i)).length})',
                            ),
                            selected:
                                _stimulusFilter == _RecordStimulusFilter.tone,
                            onSelected: (_) => setState(
                              () =>
                                  _stimulusFilter = _RecordStimulusFilter.tone,
                            ),
                          ),
                          ChoiceChip(
                            label: Text(
                              'Masking (${allKeys.where(run.layout.isMasking).length})',
                            ),
                            selected:
                                _stimulusFilter ==
                                _RecordStimulusFilter.masking,
                            onSelected: (_) => setState(
                              () => _stimulusFilter =
                                  _RecordStimulusFilter.masking,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: Text('All ears (${stimulusKeys.length})'),
                          selected: _earFilter == _RecordEarFilter.all,
                          onSelected: (_) =>
                              setState(() => _earFilter = _RecordEarFilter.all),
                        ),
                        ChoiceChip(
                          label: Text(
                            'Left (${stimulusKeys.where((i) => run.layout.ear(i) == 'Left').length})',
                          ),
                          selected: _earFilter == _RecordEarFilter.left,
                          onSelected: (_) => setState(
                            () => _earFilter = _RecordEarFilter.left,
                          ),
                        ),
                        ChoiceChip(
                          label: Text(
                            'Right (${stimulusKeys.where((i) => run.layout.ear(i) == 'Right').length})',
                          ),
                          selected: _earFilter == _RecordEarFilter.right,
                          onSelected: (_) => setState(
                            () => _earFilter = _RecordEarFilter.right,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (filteredKeys.isEmpty)
                    AccentCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.playlist_remove_rounded,
                            size: 36,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            run.readings.isEmpty
                                ? 'No readings recorded in this run.'
                                : allKeys.isEmpty
                                ? 'No readings at current frequencies. Export includes all original readings.'
                                : 'No readings match the selected filters.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final i in filteredKeys) ...[
                      _ReadingRowCard(
                        run: run,
                        index: i,
                        value: run.readings[i]!,
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalibrationRenameDialog extends StatefulWidget {
  const CalibrationRenameDialog({super.key, required this.name});
  final String name;
  @override
  State<CalibrationRenameDialog> createState() =>
      _CalibrationRenameDialogState();
}

class _CalibrationRenameDialogState extends State<CalibrationRenameDialog> {
  late final _controller = TextEditingController(text: widget.name);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClinicalDialog(
    icon: Icons.edit_outlined,
    showCloseButton: true,
    title: 'Rename',
    content: TextField(
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: 'Name',
        errorText: _controller.text.trim().isEmpty ? 'Enter a name.' : null,
      ),
      onSubmitted: (value) {
        if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
      },
    ),
    actions: [
      ClinicalDialogButton.secondary(
        context: context,
        label: 'Cancel',
        onPressed: () => Navigator.pop(context),
      ),
      ClinicalDialogButton.primary(
        context: context,
        label: 'Save',
        onPressed: _controller.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, _controller.text.trim()),
      ),
    ],
  );
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w700,
              fontFamily: monospace ? 'monospace' : null,
              fontSize: monospace ? 12.5 : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingRowCard extends StatelessWidget {
  final CalibrationRun run;
  const _ReadingRowCard({
    required this.run,
    required this.index,
    required this.value,
  });

  final int index;
  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isLeft = run.layout.ear(index) == 'Left';
    final isMasking = run.layout.isMasking(index);
    final phaseBg = isMasking
        ? clinical.fsModeContainer
        : clinical.standardModeContainer;
    final phaseFg = isMasking
        ? clinical.onFsModeContainer
        : clinical.onStandardModeContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: phaseBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isLeft ? 'L' : 'R',
              style: theme.textTheme.labelLarge?.copyWith(
                color: phaseFg,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${run.layout.stimulus(index)} · ${run.layout.ear(index)} · ${run.layout.frequency(index)} Hz',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'App level ${CalibrationRun.volume(index).toStringAsFixed(2)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$value dB SPL',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: isMasking ? clinical.fsMode : scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
