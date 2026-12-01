import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../data/attendance_summary.dart';

class AttendanceExcelExport {
  const AttendanceExcelExport({
    required this.fileName,
    required this.sheetName,
    required this.bytes,
    required this.rowCount,
  });

  final String fileName;
  final String sheetName;
  final Uint8List bytes;
  final int rowCount;
}

AttendanceExcelExport buildAttendanceExcelExport({
  required String fileName,
  required String sheetName,
  required String periodColumnLabel,
  required Iterable<AttendanceSummaryRow> rows,
  required List<AttendanceMetric> metrics,
  String query = '',
}) {
  final filteredRows = filterAttendanceSummaryRows(rows, query);
  if (filteredRows.isEmpty) {
    throw ArgumentError.value(query, 'query', '没有可导出的汇总记录');
  }

  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet();
  final sheet = excel[sheetName];
  if (defaultSheet != null && defaultSheet != sheetName) {
    excel.delete(defaultSheet);
  }
  excel.setDefaultSheet(sheetName);

  final headerStyle = CellStyle(
    fontColorHex: ExcelColor.white,
    backgroundColorHex: ExcelColor.fromHexString('#C43D28'),
    horizontalAlign: HorizontalAlign.Center,
    verticalAlign: VerticalAlign.Center,
    textWrapping: TextWrapping.WrapText,
    bold: true,
    fontSize: 11,
  );
  final textStyle = CellStyle(
    verticalAlign: VerticalAlign.Center,
    textWrapping: TextWrapping.WrapText,
    fontSize: 10,
  );
  final centeredTextStyle = CellStyle(
    horizontalAlign: HorizontalAlign.Center,
    verticalAlign: VerticalAlign.Center,
    textWrapping: TextWrapping.WrapText,
    fontSize: 10,
  );
  final integerStyle = CellStyle(
    horizontalAlign: HorizontalAlign.Right,
    verticalAlign: VerticalAlign.Center,
    numberFormat: const CustomNumericNumFormat(formatCode: '#,##0'),
    fontSize: 10,
  );
  final decimalStyle = CellStyle(
    horizontalAlign: HorizontalAlign.Right,
    verticalAlign: VerticalAlign.Center,
    numberFormat: const CustomNumericNumFormat(formatCode: '#,##0.0'),
    fontSize: 10,
  );
  final totalTextStyle = CellStyle(
    backgroundColorHex: ExcelColor.fromHexString('#FDECE8'),
    verticalAlign: VerticalAlign.Center,
    bold: true,
    fontSize: 10,
    topBorder: Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: ExcelColor.fromHexString('#C43D28'),
    ),
  );
  final totalIntegerStyle = CellStyle(
    backgroundColorHex: ExcelColor.fromHexString('#FDECE8'),
    horizontalAlign: HorizontalAlign.Right,
    verticalAlign: VerticalAlign.Center,
    bold: true,
    numberFormat: const CustomNumericNumFormat(formatCode: '#,##0'),
    fontSize: 10,
    topBorder: Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: ExcelColor.fromHexString('#C43D28'),
    ),
  );
  final totalDecimalStyle = CellStyle(
    backgroundColorHex: ExcelColor.fromHexString('#FDECE8'),
    horizontalAlign: HorizontalAlign.Right,
    verticalAlign: VerticalAlign.Center,
    bold: true,
    numberFormat: const CustomNumericNumFormat(formatCode: '#,##0.0'),
    fontSize: 10,
    topBorder: Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: ExcelColor.fromHexString('#C43D28'),
    ),
  );

  final headers = <String>[
    periodColumnLabel,
    '姓名',
    'UserID',
    '所属规则',
    '部门',
    ...metrics.map((metric) => metric.label),
  ];
  for (var columnIndex = 0; columnIndex < headers.length; columnIndex++) {
    sheet.updateCell(
      CellIndex.indexByColumnRow(columnIndex: columnIndex, rowIndex: 0),
      TextCellValue(headers[columnIndex]),
      cellStyle: headerStyle,
    );
  }

  for (var rowIndex = 0; rowIndex < filteredRows.length; rowIndex++) {
    final row = filteredRows[rowIndex];
    final excelRowIndex = rowIndex + 1;
    final textValues = <String>[
      row.periodLabel,
      row.name,
      row.userId,
      row.ruleNames,
      row.departments,
    ];
    for (var columnIndex = 0; columnIndex < textValues.length; columnIndex++) {
      sheet.updateCell(
        CellIndex.indexByColumnRow(
          columnIndex: columnIndex,
          rowIndex: excelRowIndex,
        ),
        TextCellValue(textValues[columnIndex]),
        cellStyle: columnIndex == 0 ? centeredTextStyle : textStyle,
      );
    }
    for (var metricIndex = 0; metricIndex < metrics.length; metricIndex++) {
      final metric = metrics[metricIndex];
      sheet.updateCell(
        CellIndex.indexByColumnRow(
          columnIndex: textValues.length + metricIndex,
          rowIndex: excelRowIndex,
        ),
        _metricCellValue(row.valueOf(metric), metric),
        cellStyle: metric.decimalPlaces == 0 ? integerStyle : decimalStyle,
      );
    }
  }

  final totalRowIndex = filteredRows.length + 1;
  final totalValues = <String>['合计', '${filteredRows.length} 条', '', '', ''];
  for (var columnIndex = 0; columnIndex < totalValues.length; columnIndex++) {
    sheet.updateCell(
      CellIndex.indexByColumnRow(
        columnIndex: columnIndex,
        rowIndex: totalRowIndex,
      ),
      TextCellValue(totalValues[columnIndex]),
      cellStyle: totalTextStyle,
    );
  }
  for (var metricIndex = 0; metricIndex < metrics.length; metricIndex++) {
    final metric = metrics[metricIndex];
    final total = filteredRows.fold<double>(
      0,
      (sum, row) => sum + row.valueOf(metric),
    );
    sheet.updateCell(
      CellIndex.indexByColumnRow(
        columnIndex: totalValues.length + metricIndex,
        rowIndex: totalRowIndex,
      ),
      _metricCellValue(total, metric),
      cellStyle: metric.decimalPlaces == 0
          ? totalIntegerStyle
          : totalDecimalStyle,
    );
  }

  sheet.setColumnWidth(0, 14);
  sheet.setColumnWidth(1, 16);
  sheet.setColumnWidth(2, 16);
  sheet.setColumnWidth(3, 24);
  sheet.setColumnWidth(4, 28);
  for (var metricIndex = 0; metricIndex < metrics.length; metricIndex++) {
    sheet.setColumnWidth(5 + metricIndex, 18);
  }
  sheet.setRowHeight(0, 36);
  for (var rowIndex = 1; rowIndex <= totalRowIndex; rowIndex++) {
    sheet.setRowHeight(rowIndex, 28);
  }

  final bytes = excel.save();
  if (bytes == null) {
    throw StateError('生成 Excel 文件失败');
  }
  return AttendanceExcelExport(
    fileName: fileName,
    sheetName: sheetName,
    bytes: Uint8List.fromList(bytes),
    rowCount: filteredRows.length,
  );
}

CellValue _metricCellValue(double value, AttendanceMetric metric) {
  if (metric.decimalPlaces == 0) {
    return IntCellValue(value.round());
  }
  return DoubleCellValue(value);
}
