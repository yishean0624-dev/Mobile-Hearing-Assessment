import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';

class CalibrationExport {
  static String _malaysiaTime(String timestamp) {
    final time = DateTime.parse(timestamp)
        .toUtc()
        .add(const Duration(hours: 8));
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }

  static Uint8List workbook(CalibrationRun run) {
    final book = Excel.createExcel();
    final setup = book['Setup'];
    book.delete('Sheet1');
    for (final entry in {
      'Created (Malaysia time, UTC+8)': _malaysiaTime(run.createdAt),
      'Phone media volume (%)': '${run.mediaVolume * 100}',
      ...run.equipment,
    }.entries) {
      setup.appendRow([TextCellValue(entry.key), TextCellValue(entry.value)]);
    }
    final sheet = book['Readings'];
    sheet.appendRow(
      [
        'Ear',
        'Frequency Hz',
        'App tone level (0-1)',
        'Measured dB SPL',
      ].map(TextCellValue.new).toList(),
    );
    for (var i = 0; i < CalibrationRun.count; i++) {
      sheet.appendRow([
        TextCellValue(CalibrationRun.ear(i)),
        IntCellValue(CalibrationRun.frequency(i)),
        DoubleCellValue(CalibrationRun.volume(i)),
        if (run.readings[i] != null)
          DoubleCellValue(run.readings[i]!)
        else
          null,
      ]);
    }
    return Uint8List.fromList(book.encode()!);
  }

  static Future<bool> save(CalibrationRun run) async =>
      await const MethodChannel(
        'auricheck/calibration_export',
      ).invokeMethod<bool>('save', {
        'bytes': workbook(run),
        'name':
            'calibration_${run.createdAt.replaceAll(RegExp(r'[^0-9]'), '')}.xlsx',
      }) ??
      false;
}
