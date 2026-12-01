import 'attendance_excel_builder.dart';

Future<String?> saveAttendanceExcelToFallbackLocation(
  AttendanceExcelExport export,
) {
  throw UnsupportedError('当前平台没有可用的 Excel 保存方式');
}
