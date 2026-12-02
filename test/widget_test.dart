import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:devops_management/main.dart';
import 'package:devops_management/core/theme/app_theme.dart';
import 'package:devops_management/features/auth/models/user_session.dart';
import 'package:devops_management/features/auth/presentation/github_auth_screen.dart';
import 'package:devops_management/features/auth/presentation/role_selection_screen.dart';
import 'package:devops_management/features/home/presentation/role_dashboard_preview.dart';
import 'package:devops_management/features/reminders/presentation/reminders_screen.dart';
import 'package:devops_management/features/settings/presentation/settings_screen.dart';
import 'package:devops_management/features/work_notes/presentation/work_notes_screen.dart';
import 'package:devops_management/features/work_notes/models/work_note.dart';
import 'package:devops_management/features/releases/models/release_request.dart';

Widget _wrapNarrow(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.dark,
    home: child,
  );
}

void main() {
  testWidgets('WelcomeScreen renders without overflow on narrow 320x568 viewport', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const DevOpsManagementApp());
    await tester.pumpAndSettle();

    expect(find.text('DEVOPS MANAGEMENT'), findsOneWidget);
    expect(find.text('Masuk dengan GitHub Token'), findsOneWidget);
  });

  testWidgets('GitHubAuthScreen renders without overflow on narrow 320x568 viewport', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(_wrapNarrow(const GitHubAuthScreen()));
    await tester.pumpAndSettle();

    expect(find.text('GitHub Live API Auth'), findsOneWidget);
  });

  testWidgets('RoleSelectionScreen renders without overflow on narrow 320x568 viewport', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(_wrapNarrow(const RoleSelectionScreen(isDirectDemo: true)));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Peran DevOps Anda'), findsOneWidget);
  });

  testWidgets('SettingsScreen renders without overflow on narrow 320x568 viewport', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await UserSession.instance.init();
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(_wrapNarrow(const SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan & Preferensi'), findsOneWidget);
  });

  testWidgets('RemindersScreen loads without getting stuck on spinner', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.runAsync(() async {
      await tester.pumpWidget(_wrapNarrow(const RemindersScreen()));
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();

    expect(find.text('Pengingat & Alarm Tim'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('WorkNotesScreen loads without spinner lock or overflow on 320x568', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await UserSession.instance.init();
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.runAsync(() async {
      await tester.pumpWidget(_wrapNarrow(const WorkNotesScreen()));
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();

    expect(find.text('Catatan Kerja Tim'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('RoleDashboardPreview renders without overflow on 320x568', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await UserSession.instance.signIn(
      username: 'sarahchen',
      displayName: 'Sarah Chen',
      role: UserRole.developer,
      isDemo: true,
    );
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.runAsync(() async {
      await tester.pumpWidget(_wrapNarrow(const RoleDashboardPreview()));
      await Future.delayed(const Duration(milliseconds: 600));
    });
    await tester.pump();

    expect(find.text('Sarah Chen'), findsOneWidget);
  });

  test('WorkNote Supabase & SQLite serialization works correctly', () {
    const now = '2026-12-02T10:00:00Z';
    final note = WorkNote(
      workspace: 'acme-platform',
      title: 'Implement Supabase sync',
      description: '2-way sync',
      category: 'DevOps & Server',
      assignedRole: 'developer',
      authorName: 'Sarah Chen',
      status: 'in_progress',
      priority: 'Kritis',
      gitBranch: 'feature/supabase',
      createdAt: now,
    );

    final supabaseJson = note.toSupabaseJson();
    expect(supabaseJson['workspace'], 'acme-platform');
    expect(supabaseJson['is_deleted'], false);

    final parsed = WorkNote.fromSupabaseJson({
      ...supabaseJson,
      'id': 'uuid-1234',
    });
    expect(parsed.remoteId, 'uuid-1234');
    expect(parsed.isSynced, true);
  });

  test('ReleaseRequest Supabase serialization works correctly', () {
    const now = '2026-12-02T10:00:00Z';
    final rel = ReleaseRequest(
      workspace: 'acme-platform',
      repoName: 'mobile-client',
      versionTag: 'v1.2.0',
      title: 'Release Sync',
      description: 'Ready for QA',
      submittedBy: 'Sarah Chen',
      createdAt: now,
    );

    final json = rel.toSupabaseJson();
    expect(json['status'], 'pending_qa');

    final parsed = ReleaseRequest.fromSupabaseJson({
      ...json,
      'id': 'rel-uuid-999',
    });
    expect(parsed.remoteId, 'rel-uuid-999');
    expect(parsed.versionTag, 'v1.2.0');
  });
}
