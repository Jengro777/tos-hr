import 'dart:io';

import 'attendance_excel_builder.dart';

Future<String?> saveAttendanceExcelToFallbackLocation(
  AttendanceExcelExport export, {
  Directory? destinationDirectory,
}) async {
  if (Platform.isAndroid || Platform.isIOS) {
    throw UnsupportedError('保存插件尚未加载，请完整重启应用后重试');
  }

  final directory = destinationDirectory ?? await _resolveDownloadDirectory();
  var file = File(
    '${directory.path}${Platform.pathSeparator}${export.fileName}.xlsx',
  );
  var suffix = 2;
  while (await file.exists()) {
    file = File(
      '${directory.path}${Platform.pathSeparator}'
      '${export.fileName}_$suffix.xlsx',
    );
    suffix++;
  }
  await file.writeAsBytes(export.bytes, flush: true);
  return file.path;
}

Future<Directory> _resolveDownloadDirectory() async {
  final home =
      Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
  final candidates = <Directory>[
    if (home != null && home.isNotEmpty) ...[
      Directory('$home${Platform.pathSeparator}Downloads'),
      Directory('$home${Platform.pathSeparator}下载'),
    ],
    Directory.current,
  ];
  for (final directory in candidates) {
    try {
      await directory.create(recursive: true);
      return directory;
    } catch (_) {
      continue;
    }
  }
  throw FileSystemException('没有可写的 Excel 导出目录');
}
