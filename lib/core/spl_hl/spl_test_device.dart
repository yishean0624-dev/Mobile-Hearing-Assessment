import 'package:mobile_hearing_app/core/audio/device_audio.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_metadata.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';

enum SplDeviceIssue { none, headphones, volume, unavailable }

class SplTestDevice {
  Future<bool> isConnected() => DeviceAudio.connected();
  Future<List<String>> connectedOutputs() => DeviceAudio.outputs();
  Future<double?> currentVolume() async {
    try {
      return await DeviceAudio.volume();
    } catch (_) {
      return null;
    }
  }

  Future<String?> identity(CalibrationRun calibration) =>
      DeviceAudio.identity(calibration.equipment['Headphones and connection']!);
  Future<void> verifyCalibration(CalibrationRun calibration) async {
    final metadata = await CalibrationMetadata.detect();
    if (metadata['Phone model'] != calibration.equipment['Phone model']) {
      throw const UserMessage(
        'Use the phone model recorded in the default calibration.',
      );
    }
    if (metadata['Audio pack identifier'] !=
        calibration.equipment['Audio pack identifier']) {
      throw const UserMessage(
        'The installed tones differ from this calibration. Set a matching calibration in Calibration history.',
      );
    }
  }

  Future<SplDeviceIssue> check(SplTest test, {bool checkVolume = true}) async {
    final headphones = test.calibration.equipment['Headphones and connection']!;
    if (!await DeviceAudio.connected() ||
        !(await DeviceAudio.outputs()).contains(headphones)) {
      return SplDeviceIssue.headphones;
    }
    if (test.headphoneIdentity != null &&
        await DeviceAudio.identity(headphones) != test.headphoneIdentity) {
      return SplDeviceIssue.headphones;
    }
    if (checkVolume &&
        ((await DeviceAudio.volume()) - test.calibration.mediaVolume).abs() >
            .001) {
      return SplDeviceIssue.volume;
    }
    return SplDeviceIssue.none;
  }

  Future<void> restoreVolume(SplTest test) async {
    if (await check(test, checkVolume: false) != SplDeviceIssue.none) {
      throw const UserMessage(
        'Reconnect the recorded headphones before restoring volume.',
      );
    }
    await DeviceAudio.setVolume(test.calibration.mediaVolume);
    if (await check(test) != SplDeviceIssue.none) {
      throw const UserMessage(
        'The recorded phone volume could not be restored. Check the device and retry.',
      );
    }
  }

  static String message(SplDeviceIssue issue) => switch (issue) {
    SplDeviceIssue.none => '',
    SplDeviceIssue.headphones =>
      'Reconnect the recorded headphones, then retry.',
    SplDeviceIssue.volume => 'Phone media volume changed. Restore the recorded volume before replaying.',
    SplDeviceIssue.unavailable =>
      'Headphones and volume could not be checked. Reconnect and retry.',
  };
}
