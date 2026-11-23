import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';

/// Reads the human-readable workbook exported by this app, without changing units.
class CalibrationImport {
  static Future<CalibrationRun?> pick() async {
    try {
      final bytes = await const MethodChannel('auricheck/calibration_export')
          .invokeMethod<Uint8List>('open');
      return bytes == null ? null : decode(bytes);
    } on MissingPluginException {
      throw const UserMessage(
        'Excel import is unavailable in this installed build. Stop the app and run a full Android rebuild, then try again. Hot reload does not add the file picker.',
      );
    } on PlatformException catch (error) {
      throw UserMessage(switch (error.code) {
        'BUSY' =>
          'A file picker is already open. Close it and try importing again.',
        'CLOSED' =>
          'File selection was interrupted. Open Import Excel and try again.',
        _ => 'The Excel file could not be opened. Choose a locally available .xlsx file and try again.',
      });
    }
  }

  static CalibrationRun decode(List<int> bytes) {
    try {
      if (bytes.length > 10 * 1024 * 1024) throw const FormatException();
      final book = Excel.decodeBytes(bytes);
      if (book.tables.containsKey('Masking Readings')) {
        throw const UserMessage(
          'Only tone-only calibration exports can be imported. Choose a file with 180 pure-tone points.',
        );
      }
      final setup = book.tables['Setup'];
      if (setup == null) throw const FormatException();
      final values = <String, String>{};
      for (final row in setup.rows) {
        if (row.every((cell) => cell?.value == null)) continue;
        final key = row.first?.value?.toString() ?? '';
        if (key.isEmpty || row.length < 2 || values.containsKey(key)) {
          throw const FormatException();
        }
        values[key] = row[1]?.value?.toString() ?? '';
      }
      final volume =
          double.parse(values.remove('Phone media volume (%)')!) / 100;
      if (!volume.isFinite || volume <= 0 || volume > 1) {
        throw const FormatException();
      }
      final date = values.remove('Created (Malaysia time, UTC+8)')!;
      if (!RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$').hasMatch(date)) {
        throw const FormatException();
      }
      final local = DateTime.parse('${date.replaceFirst(' ', 'T')}Z');
      if (local.toIso8601String().substring(0, 19) !=
          date.replaceFirst(' ', 'T')) {
        throw const FormatException();
      }
      for (final key in [
        'Phone model',
        'Headphones and connection',
        'Audio pack identifier',
      ]) {
        if ((values[key] ?? '').trim().isEmpty) throw const FormatException();
      }
      final run = CalibrationRun(
        name: values.remove('Run name') ?? '',
        equipment: values,
        mediaVolume: volume,
        createdAt: local.subtract(const Duration(hours: 8)).toIso8601String(),
        includesMasking: book.tables.containsKey('Masking Readings'),
      );
      void readings(String name, int offset, String level) {
        final sheet = book.tables[name];
        if (sheet == null || sheet.rows.isEmpty) throw const FormatException();
        final headers = sheet.rows.first
            .map((c) => c?.value?.toString())
            .toList();
        if (headers.length != 4 ||
            headers.join('|') != 'Ear|Frequency Hz|$level|Measured dB SPL') {
          throw const FormatException();
        }
        final seen = <int>{};
        for (final row in sheet.rows.skip(1)) {
          if (row.every((c) => c?.value == null)) continue;
          if (row.length != 4) throw const FormatException();
          final ear = row[0]?.value?.toString();
          final frequency = double.parse(row[1]!.value.toString());
          final amplitude = double.parse(row[2]!.value.toString());
          final step = (amplitude * 10).round();
          if (!['Left', 'Right'].contains(ear) ||
              !CalibrationRun.frequencies.contains(frequency) ||
              !amplitude.isFinite ||
              step < 1 ||
              step > 10 ||
              (amplitude - step / 10).abs() > 0.000001) {
            throw const FormatException();
          }
          final index =
              offset +
              (ear == 'Right' ? 90 : 0) +
              CalibrationRun.frequencies.indexOf(frequency.toInt()) * 10 +
              step -
              1;
          if (!seen.add(index)) throw const FormatException();
          final cell = row[3]?.value;
          if (cell != null && cell.toString().trim().isNotEmpty) {
            run.record(index, double.parse(cell.toString()));
          }
        }
        if (seen.length != 180) throw const FormatException();
      }

      readings('Readings', 0, 'App tone level (0-1)');
      if (run.includesMasking) {
        readings('Masking Readings', 180, 'App masking level (0-1)');
      }
      return run;
    } on UserMessage {
      rethrow;
    } catch (_) {
      throw const UserMessage(
        'This file is not a valid calibration export. Choose an unchanged Excel file exported by this app.',
      );
    }
  }
}
