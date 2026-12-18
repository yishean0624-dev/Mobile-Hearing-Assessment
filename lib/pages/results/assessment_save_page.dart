import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/data/storage/storage_manager.dart';
import 'package:mobile_hearing_app/pages/results/assessment_score_page.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

/// Owns the finished result until saving succeeds or the user discards it.
/// This route has no playback controls or connection to the trial engine.
class AssessmentSavePage extends StatefulWidget {
  const AssessmentSavePage({super.key, required this.result});
  final Map<String, dynamic> result;

  @override
  State<AssessmentSavePage> createState() => _AssessmentSavePageState();
}

enum _SaveState { saving, failed, saved }

class _AssessmentSavePageState extends State<AssessmentSavePage> {
  var _state = _SaveState.saving;

  @override
  void initState() {
    super.initState();
    _save();
  }

  Future<void> _save() async {
    try {
      await StorageManager.addTestResult(widget.result);
    } catch (_) {
      if (mounted) setState(() => _state = _SaveState.failed);
      return;
    }
    // Leave any foreground return check on top of this route.
    if (mounted) setState(() => _state = _SaveState.saved);
  }

  void _retry() {
    if (_state != _SaveState.failed) return;
    setState(() => _state = _SaveState.saving);
    _save();
  }

  Future<void> _confirmExit() async {
    if (_state != _SaveState.failed ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        title: 'Discard unsaved results?',
        subtitle: 'If you leave now, you will lose the unsaved assessment.',
        icon: Icons.delete_outline_rounded,
        tone: ClinicalDialogTone.danger,
        stackActions: true,
        actions: [
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Keep results',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          ClinicalDialogButton.secondary(
            context: dialogContext,
            label: 'Discard and exit',
            danger: true,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (discard == true && mounted && _state == _SaveState.failed) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_state == _SaveState.saved) {
      return ScoreGaugeScreen(data: widget.result);
    }
    final failed = _state == _SaveState.failed;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: SafeArea(
          child: ClinicalDialog(
            centered: true,
            icon: failed
                ? Icons.save_outlined
                : Icons.check_circle_outline_rounded,
            tone: failed
                ? ClinicalDialogTone.danger
                : ClinicalDialogTone.primary,
            title: failed ? 'Unable to save results' : 'Assessment completed',
            subtitle: failed
                ? 'Your assessment is complete. Keep this screen open and retry saving. You do not need to repeat the test.'
                : 'Saving your results… Please keep this screen open.',
            content: failed
                ? null
                : const Center(child: CircularProgressIndicator()),
            stackActions: true,
            actions: [
              if (failed) ...[
                GradientActionButton(
                  label: 'Retry saving',
                  icon: Icons.refresh_rounded,
                  enabled: true,
                  onPressed: _retry,
                ),
                ClinicalDialogButton.subtle(
                  context: context,
                  label: 'Exit assessment',
                  onPressed: _confirmExit,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
