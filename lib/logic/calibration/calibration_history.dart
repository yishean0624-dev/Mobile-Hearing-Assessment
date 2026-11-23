import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';

class CalibrationHistory {
  CalibrationHistory(this.runs, this.defaultId, {Set<String>? deletedIds})
    : deletedIds = deletedIds ?? {};
  final Map<String, CalibrationRun> runs;
  final String? defaultId;
  final Set<String> deletedIds;
}
