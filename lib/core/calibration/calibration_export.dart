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
      if (run.name.isNotEmpty) 'Run name': run.name,
      ...run.equipment,
    }.entries) {
      setup.appendRow([TextCellValue(entry.key), TextCellValue(entry.value)]);
    }
    _readings(book['Readings'], run, 0, 'App tone level (0-1)');
    if (run.includesMasking) {
      _readings(book['Masking Readings'], run, 180, 'App masking level (0-1)');
    }
    for (final sheet in book.tables.values) {
      for (var column = 0; column < sheet.maxColumns; column++) {
        var longest = 0;
        for (final row in sheet.rows) {
          final text = column < row.length
              ? row[column]?.value?.toString() ?? ''
              : '';
          for (final line in text.split('\n')) {
            final length = line.runes.fold<int>(
              0,
              (sum, rune) => sum + (rune > 255 ? 2 : 1),
            );
            if (length > longest) longest = length;
          }
        }
        sheet.setColumnWidth(column, (longest + 4).clamp(12, 255).toDouble());
        for (final row in sheet.rows) {
          if (column < row.length && row[column] != null) {
            row[column]!.cellStyle = CellStyle(
              textWrapping: TextWrapping.WrapText,
            );
          }
        }
      }
      for (var rowIndex = 0; rowIndex < sheet.rows.length; rowIndex++) {
        var lines = 1;
        final row = sheet.rows[rowIndex];
        for (var column = 0; column < row.length; column++) {
          final width = sheet.getColumnWidth(column) - 4;
          final text = row[column]?.value?.toString() ?? '';
          final needed = text
              .split('\n')
              .fold<int>(
                0,
                (sum, line) =>
                    sum +
                    (line.runes.fold<int>(
                              0,
                              (n, rune) => n + (rune > 255 ? 2 : 1),
                            ) /
                            width)
                        .ceil()
                        .clamp(1, 10000),
              );
          if (needed > lines) lines = needed;
        }
        sheet.setRowHeight(rowIndex, (lines * 16 + 8).toDouble());
      }
    }
    return Uint8List.fromList(book.encode()!);
  }

  static void _readings(
    Sheet sheet,
    CalibrationRun run,
    int offset,
    String levelHeader,
  ) {
    sheet.appendRow(
      [
        'Ear',
        'Frequency Hz',
        levelHeader,
        'Measured dB SPL',
      ].map(TextCellValue.new).toList(),
    );
    for (var i = offset; i < offset + 180; i++) {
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
