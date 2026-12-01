import 'package:file_saver/file_saver.dart';

import 'attendance_excel_builder.dart';

export 'attendance_excel_builder.dart';

Future<String?> saveAttendanceExcelExport(AttendanceExcelExport export) {
  return FileSaver.instance.saveAs(
    name: export.fileName,
    bytes: export.bytes,
    fileExtension: 'xlsx',
    mimeType: MimeType.microsoftExcel,
    dialogTitle: '导出 ${export.sheetName}',
  );
}
