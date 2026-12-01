import 'package:flutter/services.dart';
import 'package:file_saver/file_saver.dart';

import 'attendance_excel_builder.dart';
import 'attendance_excel_fallback_stub.dart'
    if (dart.library.io) 'attendance_excel_fallback_io.dart';

export 'attendance_excel_builder.dart';

Future<String?> saveAttendanceExcelExport(AttendanceExcelExport export) async {
  try {
    return await FileSaver.instance.saveAs(
      name: export.fileName,
      bytes: export.bytes,
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
      dialogTitle: '导出 ${export.sheetName}',
    );
  } on MissingPluginException {
    return saveAttendanceExcelToFallbackLocation(export);
  } on PlatformException catch (error) {
    final channelUnavailable =
        error.code == 'channel-error' ||
        error.code == 'MissingPluginException' ||
        (error.message?.contains('Unable to establish connection on channel') ??
            false);
    if (channelUnavailable) {
      return saveAttendanceExcelToFallbackLocation(export);
    }
    rethrow;
  }
}
