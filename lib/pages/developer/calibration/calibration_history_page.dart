import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_export.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_import.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_metadata.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_history_storage.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_storage.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_history.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/pages/developer/calibration/calibration_page.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_history_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_restore_dialog.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class CalibrationHistoryPage extends StatefulWidget {
  const CalibrationHistoryPage({super.key});

  @override
  State<CalibrationHistoryPage> createState() => _CalibrationHistoryPageState();
}

class _CalibrationHistoryPageState extends State<CalibrationHistoryPage> {
  CalibrationHistory? _history;
  bool _busy = false;
  String? _error;
  String? _errorTarget;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // Preserve completed drafts created before history was introduced.
      var history = await CalibrationHistoryStorage.load();
      final draft = await CalibrationStorage.load();
      if (draft != null &&
          draft.nextIndex == draft.totalCount &&
          !history.runs.containsKey(draft.createdAt) &&
          !history.deletedIds.contains(draft.createdAt)) {
        await CalibrationHistoryStorage.save(draft);
        history = await CalibrationHistoryStorage.load();
      }
      if (mounted) {
        setState(() {
          _history = history;
          _error = null;
          _errorTarget = null;
        });
      }
    } catch (_) {
      _errorTarget = null;
      if (mounted) {
        setState(
          () => _error = 'Unable to load calibration history. Retry before saving changes.',
        );
      }
    }
  }

  void _dismissError() {
    setState(() {
      _error = null;
      _errorTarget = null;
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _action(Future<void> Function() action, {String? target}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _errorTarget = target;
    });
    try {
      await action();
      await _load();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = errorMessage(
            e,
            fallback:
                'The calibration record could not be saved or opened. Retry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() => _action(() async {
    final run = await CalibrationImport.pick();
    if (run == null || !mounted) return;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => CalibrationImportDialog(run: run),
    );
    if (name != null) {
      await CalibrationHistoryStorage.save(
        run.withName(name),
        replaceName: true,
      );
      _showSnack('Calibration workbook imported to history.');
    }
  }, target: 'import');

  Future<void> _rename(String id, CalibrationRun run) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => CalibrationRenameDialog(name: run.name),
    );
    if (name != null) await CalibrationHistoryStorage.rename(id, name);
  }

  Future<void> _delete(String id, CalibrationRun run) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        tone: ClinicalDialogTone.danger,
        icon: Icons.delete_outline_rounded,
        title: 'Delete calibration record?',
        subtitle:
            '${run.equipment['Headphones and connection'] ?? 'This run'}\n\nThis removes the saved history record.${_history?.defaultId == id ? ' Its default selection will also be cleared.' : ''} The current draft and exported Excel files are kept.',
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
    if (confirmed == true) {
      await CalibrationHistoryStorage.delete(id);
      _showSnack('Calibration record deleted.');
    }
  }

  Future<void> _restore(CalibrationRun run) async {
    if (run.includesMasking) {
      throw const UserMessage(
        'Historical masking runs can be viewed and exported only. Start a new tone-only run for measurements.',
      );
    }
    final metadata = await CalibrationMetadata.detect();
    if (run.equipment['Audio pack identifier'] !=
        metadata['Audio pack identifier']) {
      throw const UserMessage(
        'These readings belong to different tone files. View or export this record, or start a new run with the installed audio pack.',
      );
    }
    if (run.equipment['Phone model'] != metadata['Phone model']) {
      throw const UserMessage(
        'This run was recorded on a different phone model. View or export it here; continue measurements on the recorded phone.',
      );
    }
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => CalibrationRestoreDialog(run: run),
    );
    if (yes != true || !mounted) return;
    await CalibrationStorage.save(run);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const CalibrationPage()),
    );
  }

  Future<void> _export(CalibrationRun run) async {
    final saved = await CalibrationExport.save(run);
    if (saved) {
      _showSnack('Calibration workbook exported.');
    }
  }

  void _view(CalibrationRun run, {required bool isDefault}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CalibrationRecordSheet(run: run, isDefault: isDefault),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final entries = _history?.runs.entries.toList().reversed.toList() ?? [];

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: const CircleBackButton(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Calibration history',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DeveloperSectionHeader(
                          title: 'Saved Runs',
                          accentColor: clinical.standardMode,
                        ),
                        if (_history != null) ...[
                          const SizedBox(width: 8),
                          StatusTag(
                            label:
                                '${entries.length} ${entries.length == 1 ? 'run' : 'runs'}',
                            bg: clinical.standardModeContainer,
                            fg: clinical.onStandardModeContainer,
                          ),
                        ],
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy || _history == null ? null : _import,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: scheme.surfaceContainerLowest,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.file_upload_outlined, size: 18),
                      label: const Text(
                        'Import Excel',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (_error != null && _errorTarget == 'import') ...[
                  const SizedBox(height: 10),
                  CalibrationErrorBanner(
                    message: _error!,
                    onDismiss: _dismissError,
                  ),
                ],
                if (_error != null && _errorTarget == null) ...[
                  const SizedBox(height: 14),
                  CalibrationErrorBanner(message: _error!),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _load,
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    label: const Text('Retry'),
                  ),
                ],
                if (_history == null && _error == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (_history != null && entries.isEmpty) ...[
                  const SizedBox(height: 16),
                  const CalibrationHistoryEmptyCard(),
                ],
                if (entries.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    CalibrationHistoryRunCard(
                      run: entries[i].value,
                      isDefault: _history!.defaultId == entries[i].key,
                      busy: _busy,
                      onToggleDefault: (value) => _action(
                        () => CalibrationHistoryStorage.select(
                          value ? entries[i].key : null,
                        ),
                        target: entries[i].key,
                      ),
                      onView: () => _view(
                        entries[i].value,
                        isDefault: _history!.defaultId == entries[i].key,
                      ),
                      onRestore: () => _action(
                        () => _restore(entries[i].value),
                        target: entries[i].key,
                      ),
                      onExport: () => _action(
                        () => _export(entries[i].value),
                        target: entries[i].key,
                      ),
                      onDelete: () => _action(
                        () => _delete(entries[i].key, entries[i].value),
                        target: entries[i].key,
                      ),
                      onRename: () => _action(
                        () => _rename(entries[i].key, entries[i].value),
                        target: entries[i].key,
                      ),
                      errorMessage: _errorTarget == entries[i].key
                          ? _error
                          : null,
                      onDismissError: _dismissError,
                    ),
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
