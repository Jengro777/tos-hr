import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tospino_hr/config/sync_api_config.dart';
import 'package:tospino_hr/config/wecom_config.dart';
import 'package:tospino_hr/data/attendance_database.dart';
import 'package:tospino_hr/data/connection_status.dart';
import 'package:tospino_hr/screens/settings_page.dart';
import 'package:tospino_hr/services/sync_api_server.dart';

void main() {
  testWidgets('keeps a failed sync result open until the user closes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final server = createSyncApiServer(
      config: const SyncApiConfig(),
      onSync: (_) async => const SyncApiExecution(
        statusCode: 500,
        success: false,
        message: '未使用',
      ),
    );
    addTearDown(server.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          config: const WecomConfig(
            corpId: 'ww-test-corp',
            agentId: '1000012',
            secret: 'test-secret',
          ),
          database: _FakeSettingsDatabase(),
          onSync: (mode, dataset, onProgress) async {
            onProgress?.call('同步失败：企业微信拒绝了当前 IP 的请求');
            return false;
          },
          onCheckWeCom: () async => ConnectionStatus(
            connected: true,
            message: '连接正常',
            checkedAt: DateTime.now(),
          ),
          syncApiServer: server,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final checkinsOption = find.text('打卡记录').first;
    await tester.ensureVisible(checkinsOption);
    await tester.pumpAndSettle();
    await tester.tap(checkinsOption);
    await tester.pumpAndSettle();

    expect(find.text('增量获取打卡记录失败'), findsOneWidget);
    expect(find.text('同步失败：企业微信拒绝了当前 IP 的请求'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '关闭'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('同步失败：企业微信拒绝了当前 IP 的请求'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '关闭'));
    await tester.pumpAndSettle();

    expect(find.text('同步失败：企业微信拒绝了当前 IP 的请求'), findsNothing);
    expect(find.text('增量获取打卡记录失败'), findsNothing);
  });
}

class _FakeSettingsDatabase extends AttendanceDatabase {
  @override
  Future<ConnectionStatus> checkConnection() async {
    return ConnectionStatus(
      connected: true,
      message: '连接正常',
      checkedAt: DateTime.now(),
    );
  }

  @override
  Future<AttendanceDatabaseStats> loadStats() async {
    return const AttendanceDatabaseStats(
      checkinRecordCount: 0,
      monthlyReportCount: 0,
    );
  }

  @override
  Future<void> close() async {}
}
