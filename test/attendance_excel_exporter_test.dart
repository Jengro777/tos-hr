import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospino_hr/data/attendance_summary.dart';
import 'package:tospino_hr/services/attendance_excel_builder.dart';
import 'package:tospino_hr/services/attendance_excel_fallback_io.dart';

void main() {
  test('builds a typed monthly Excel workbook from filtered rows', () {
    final export = buildAttendanceExcelExport(
      fileName: '企业微信月报_2026-11-01_2026-11-30',
      sheetName: '月报',
      periodColumnLabel: '月份',
      rows: [
        _row(
          month: 11,
          name: '吴振国',
          userId: 'PM07',
          expectedDays: 20,
          regularWorkHours: 160.5,
        ),
        _row(
          month: 11,
          name: '蒙林昌',
          userId: 'test03',
          expectedDays: 21,
          regularWorkHours: 164,
        ),
      ],
      metrics: const [
        AttendanceMetric.expectedDays,
        AttendanceMetric.regularWorkHours,
      ],
      query: '蒙林昌',
    );

    expect(export.fileName, '企业微信月报_2026-11-01_2026-11-30');
    expect(export.rowCount, 1);

    final workbook = Excel.decodeBytes(export.bytes);
    final sheet = workbook['月报'];
    expect(sheet.maxRows, 3);
    expect(_text(sheet, 0, 0), '月份');
    expect(_text(sheet, 0, 1), '姓名');
    expect(_text(sheet, 0, 5), '应出勤天数(天)');
    expect(_text(sheet, 1, 1), '蒙林昌');
    expect(_text(sheet, 1, 2), 'test03');
    expect(_integer(sheet, 1, 5), 21);
    expect(_decimal(sheet, 1, 6), 164);
    expect(_text(sheet, 2, 0), '合计');
    expect(_integer(sheet, 2, 5), 21);
    expect(_decimal(sheet, 2, 6), 164);
  });

  test('writes aggregate totals for annual exports', () {
    final export = buildAttendanceExcelExport(
      fileName: '企业微信年报_2026',
      sheetName: '年报',
      periodColumnLabel: '年份',
      rows: [
        _row(
          month: 11,
          name: '吴振国',
          userId: 'PM07',
          expectedDays: 20,
          regularWorkHours: 160.5,
        ),
        _row(
          month: 12,
          name: '蒙林昌',
          userId: 'test03',
          expectedDays: 21,
          regularWorkHours: 164,
        ),
      ],
      metrics: const [
        AttendanceMetric.expectedDays,
        AttendanceMetric.regularWorkHours,
      ],
    );

    final sheet = Excel.decodeBytes(export.bytes)['年报'];
    expect(sheet.maxRows, 4);
    expect(_text(sheet, 3, 0), '合计');
    expect(_text(sheet, 3, 1), '2 条');
    expect(_integer(sheet, 3, 5), 41);
    expect(_decimal(sheet, 3, 6), 324.5);
  });

  test('rejects an empty export instead of writing a header-only file', () {
    expect(
      () => buildAttendanceExcelExport(
        fileName: 'empty',
        sheetName: '月报',
        periodColumnLabel: '月份',
        rows: [
          _row(
            month: 11,
            name: '吴振国',
            userId: 'PM07',
            expectedDays: 20,
            regularWorkHours: 160.5,
          ),
        ],
        metrics: const [AttendanceMetric.expectedDays],
        query: '不存在',
      ),
      throwsArgumentError,
    );
  });

  test(
    'writes a fallback file when no save-dialog plugin is available',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'tospino_hr_excel_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final export = buildAttendanceExcelExport(
        fileName: 'fallback_report',
        sheetName: '月报',
        periodColumnLabel: '月份',
        rows: [
          _row(
            month: 11,
            name: '吴振国',
            userId: 'PM07',
            expectedDays: 20,
            regularWorkHours: 160.5,
          ),
        ],
        metrics: const [AttendanceMetric.expectedDays],
      );

      final path = await saveAttendanceExcelToFallbackLocation(
        export,
        destinationDirectory: directory,
      );

      final savedPath = path!;
      expect(savedPath, endsWith('fallback_report.xlsx'));
      expect(await File(savedPath).exists(), isTrue);
      final workbook = Excel.decodeBytes(await File(savedPath).readAsBytes());
      expect(workbook.tables, isNotEmpty);
    },
  );
}

AttendanceSummaryRow _row({
  required int month,
  required String name,
  required String userId,
  required double expectedDays,
  required double regularWorkHours,
}) {
  return AttendanceSummaryRow(
    year: 2026,
    month: month,
    name: name,
    userId: userId,
    ruleNames: '平台打卡',
    departments: 'Tospino/平台',
    sourceRecordCount: 42,
    metrics: {
      for (final metric in AttendanceMetric.values) metric: 0,
      AttendanceMetric.expectedDays: expectedDays,
      AttendanceMetric.regularWorkHours: regularWorkHours,
    },
  );
}

String? _text(Sheet sheet, int row, int column) {
  final value = sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
      .value;
  return value is TextCellValue ? value.value.text : null;
}

int? _integer(Sheet sheet, int row, int column) {
  final value = sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
      .value;
  return value is IntCellValue ? value.value : null;
}

double? _decimal(Sheet sheet, int row, int column) {
  final value = sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
      .value;
  return switch (value) {
    DoubleCellValue() => value.value,
    IntCellValue() => value.value.toDouble(),
    _ => null,
  };
}
