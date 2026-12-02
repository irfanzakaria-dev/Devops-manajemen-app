import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:devops_management/main.dart';
import 'package:devops_management/features/work_notes/models/work_note.dart';
import 'package:devops_management/features/releases/models/release_request.dart';

void main() {
  testWidgets('DevOpsManagementApp renders WelcomeScreen when unauthenticated', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const DevOpsManagementApp());
    await tester.pumpAndSettle();

    expect(find.text('DEVOPS MANAGEMENT'), findsOneWidget);
    expect(find.text('Masuk dengan GitHub Token'), findsOneWidget);
  });

  test('WorkNote Supabase & SQLite serialization works correctly', () {
    final now = '2026-12-02T10:00:00Z';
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
    final now = '2026-12-02T10:00:00Z';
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
