import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tospino_hr/config/wecom_config.dart';
import 'package:tospino_hr/data/attendance_database.dart';
import 'package:tospino_hr/data/attendance_summary.dart';
import 'package:tospino_hr/data/connection_status.dart';
import 'package:tospino_hr/main.dart';

void main() {
  testWidgets('shows the check-in workspace when config is missing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const WecomCheckinApp(
        config: WecomConfig(corpId: '', agentId: '', secret: ''),
        initialAuthenticated: true,
      ),
    );

    expect(find.text('Tospino-HR'), findsOneWidget);
    expect(find.text('企业微信配置尚未完成'), findsOneWidget);
    expect(find.text('查询记录'), findsOneWidget);
  });

  testWidgets('shows all three report modes on a phone-width layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = _ReportingAttendanceDatabase();

    await tester.pumpWidget(
      WecomCheckinApp(
        config: WecomConfig(
          corpId: 'ww-test-corp',
          agentId: '1000012',
          secret: 'test-secret',
        ),
        database: database,
        initialAuthenticated: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('打卡明细'), findsOneWidget);
    expect(find.text('月报'), findsOneWidget);
    expect(find.text('年报'), findsOneWidget);
    expect(find.text('历史汇总'), findsOneWidget);
    await tester.tap(find.text('月报'));
    await tester.pumpAndSettle();
    final previousMonth = DateTime(
      DateTime.now().year,
      DateTime.now().month - 1,
    );
    final previousMonthStart =
        '${previousMonth.year}-'
        '${previousMonth.month.toString().padLeft(2, '0')}-01';
    final previousMonthEnd = DateTime(
      previousMonth.year,
      previousMonth.month + 1,
      0,
    );
    final previousMonthEndText =
        '${previousMonthEnd.year}-'
        '${previousMonthEnd.month.toString().padLeft(2, '0')}-'
        '${previousMonthEnd.day.toString().padLeft(2, '0')}';
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    expect(find.text('开始日期'), findsOneWidget);
    expect(find.text('结束日期'), findsOneWidget);
    expect(find.text(previousMonthStart), findsOneWidget);
    expect(find.text(previousMonthEndText), findsOneWidget);
    expect(find.text('查看月报'), findsOneWidget);
    expect(find.text('成员 UserID'), findsNothing);
    await tester.tap(find.text('查看月报'));
    await tester.pumpAndSettle();
    expect(find.text('吴振国'), findsOneWidget);
    expect(find.text('导出 Excel'), findsOneWidget);
    await tester.tap(find.text('年报'));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
    expect(find.text('成员 UserID'), findsNothing);
    expect(find.text('查看年报'), findsOneWidget);
    expect(find.text('成员筛选'), findsOneWidget);
    expect(find.textContaining('动态获取'), findsNothing);
    await tester.tap(find.text('查看年报'));
    await tester.pumpAndSettle();
    expect(find.text('导出 Excel'), findsOneWidget);
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    expect(find.text('连接状态'), findsOneWidget);
    expect(find.text('数据库'), findsWidgets);
    expect(find.text('企业微信'), findsOneWidget);
    expect(find.textContaining('测试连接'), findsNWidgets(2));
    expect(find.text('同步 API'), findsOneWidget);
    expect(find.text('数据库地址'), findsOneWidget);
    expect(find.text('AgentId'), findsOneWidget);
    expect(find.text('打卡 Secret'), findsOneWidget);
    await tester.ensureVisible(find.text('全量覆盖'));
    await tester.pumpAndSettle();
    expect(find.text('增量同步'), findsWidgets);
    expect(find.text('全量覆盖'), findsOneWidget);
    expect(find.text('打卡记录'), findsNWidgets(2));
    expect(find.text('月报'), findsNWidgets(2));
    expect(find.text('全部数据'), findsNWidgets(2));
    await tester.tap(find.text('全部数据').last);
    await tester.pumpAndSettle();
    expect(find.text('我已知晓全量获取时间较长，期间不可离开页面'), findsOneWidget);
    final confirmFinder = find.widgetWithText(FilledButton, '开始全量获取');
    expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);
    await tester.enterText(
      find.byType(TextField).last,
      '我已知晓全量获取时间较长，期间不可离开页面',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNotNull);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('年报'), const Offset(-160, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('历史汇总'));
    await tester.pumpAndSettle();
    expect(find.text('开始'), findsOneWidget);
    expect(find.text('结束'), findsOneWidget);
    expect(find.text('全部日期'), findsOneWidget);
    expect(find.text('成员 UserID'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a prompt when the database is unavailable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      WecomCheckinApp(
        config: const WecomConfig(
          corpId: 'ww-test-corp',
          agentId: '1000012',
          secret: 'test-secret',
        ),
        database: _UnavailableAttendanceDatabase(),
        initialAuthenticated: true,
      ),
    );
    await tester.tap(find.text('查询记录'));
    await tester.pumpAndSettle();

    expect(find.textContaining('数据库不可用'), findsWidgets);
  });
}

class _FakeAttendanceDatabase extends AttendanceDatabase {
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
  Future<List<AttendanceSummaryRow>> loadSummary({
    required int firstYear,
    required int lastYear,
    Set<String> userIds = const {},
  }) async {
    return const [];
  }

  @override
  Future<void> close() async {}
}

class _UnavailableAttendanceDatabase extends _FakeAttendanceDatabase {
  @override
  Future<ConnectionStatus> checkConnection() async {
    return ConnectionStatus(
      connected: false,
      message: '数据库不可用',
      checkedAt: DateTime.now(),
    );
  }
}

class _ReportingAttendanceDatabase extends _FakeAttendanceDatabase {
  @override
  Future<List<AttendanceSummaryRow>> loadMonthlySummary({
    required DateTime firstMonth,
    required DateTime lastMonth,
    Set<String> userIds = const {},
  }) async {
    return [_summaryRow(month: firstMonth.month)];
  }

  @override
  Future<List<AttendanceSummaryRow>> loadSummary({
    required int firstYear,
    required int lastYear,
    Set<String> userIds = const {},
  }) async {
    return [_summaryRow()];
  }
}

AttendanceSummaryRow _summaryRow({int? month}) {
  return AttendanceSummaryRow(
    year: DateTime.now().year,
    month: month,
    name: '吴振国',
    userId: 'PM07',
    ruleNames: '平台打卡',
    departments: 'Tospino/平台',
    sourceRecordCount: 42,
    metrics: {
      for (final metric in AttendanceMetric.values) metric: 0,
      AttendanceMetric.expectedDays: 20,
      AttendanceMetric.regularWorkHours: 160.5,
    },
  );
}
