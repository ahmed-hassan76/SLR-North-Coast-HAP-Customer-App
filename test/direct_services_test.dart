import 'dart:convert';

import 'package:customer_app/config/app_feature_registry.dart';
import 'package:customer_app/config/app_services.dart';
import 'package:customer_app/models/resident.dart';
import 'package:customer_app/models/submissions.dart';
import 'package:customer_app/screens/direct_request_screen.dart';
import 'package:customer_app/screens/feedback_screen.dart';
import 'package:customer_app/screens/my_requests_screen.dart';
import 'package:customer_app/screens/services_tab.dart';
import 'package:customer_app/services/mock_auth_service.dart';
import 'package:customer_app/services/request_center.dart';
import 'package:customer_app/services/submission_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('hap/stay_storage');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const resident = MockAuthService.demoResident;
  final disk = <String, String>{};
  var fail = false;
  setUp(() {
    disk.clear();
    fail = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') {
        return [
          for (final e in disk.entries)
            if (e.key.startsWith(call.arguments as String)) e.value,
        ];
      }
      expect(call.method, 'replace');
      if (fail) throw PlatformException(code: 'write_failure');
      final key = call.arguments['key'] as String;
      if (disk[key] != call.arguments['expected']) return false;
      disk[key] = call.arguments['value'] as String;
      return true;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'all direct services and actions are configured and included in guidance',
    () {
      expect(AppService.values.map((s) => s.label), [
        'Request QR Code',
        'File a Complaint',
        'Work Permit',
        'Consumption Fee',
        'Add Family Member to Unit',
        'Housekeeping',
        'Landscaping',
        'House Maintenance',
        'Public Area Maintenance',
      ]);
      expect(AppService.permit.actions, [
        'Issue Work Permit',
        'Renew Work Permit',
      ]);
      expect(AppService.consumption.actions, ['Payment', 'Retrieval']);
      for (final s in AppService.values) {
        expect(
          topicsByIntent[ChatIntent.directServices]!.reply,
          contains(s.label),
        );
      }
      expect(
        topicsByIntent[ChatIntent.appointmentHours]!.reply,
        contains('3:00 PM'),
      );
      expect(
        topicsByIntent[ChatIntent.departmentServices]!.reply,
        contains('Core Modifications (Post-Handover)'),
      );
    },
  );

  test('direct requests survive reopening, remain resident-specific and keep legacy items', () async {
    final center = RequestCenter();
    await center.loadFor(resident.id);
    await expectLater(
      center.saveDirect(resident, AppService.permit),
      throwsStateError,
    );
    final a = await center.saveDirect(
      resident,
      AppService.permit,
      action: 'Renew Work Permit',
    );
    final b = await center.saveDirect(
      resident,
      AppService.consumption,
      action: 'Payment',
      details: ' Contact me ',
    );
    expect(a.reference, isNot(b.reference));
    expect(a.scheduledFor, isNull);
    const other = Resident(
      id: 'OTHER',
      name: 'Other resident',
      phone: '01100000000',
    );
    await center.saveDirect(other, AppService.landscaping);
    final reopened = RequestCenter();
    await reopened.loadFor(resident.id);
    expect(
      reopened.items
          .where((r) => r.kind == RequestKind.direct)
          .map((r) => r.reference),
      unorderedEquals([a.reference, b.reference]),
    );
    expect(reopened.items.any((r) => r.reference == 'TS-24790'), isTrue);
    final stored = jsonDecode(disk.values.first) as Map;
    expect(stored['residentId'], resident.id);
    expect(stored['phone'], resident.phone);
    expect(stored.containsKey('startMinute'), isFalse);
    await reopened.loadFor(other.id);
    expect(
      reopened.items.where((r) => r.kind == RequestKind.direct).single.title,
      'Landscaping',
    );
    fail = true;
    await expectLater(
      reopened.saveDirect(other, AppService.qr),
      throwsA(isA<PlatformException>()),
    );
    expect(disk, hasLength(3));
  });

  test('complaints keep category, structured pet concern and follow-up on the same record', () async {
    final auth = MockAuthService()
      ..login(resident.phone, MockAuthService.demoPassword);
    final repo = SubmissionRepository(auth);
    expect(ComplaintReason.values.map((r) => r.label), [
      'Neighbors',
      'Disturbance',
      'Employee Attitude',
      'Pets',
    ]);
    expect(ComplaintReason.petTypes, ['Unleashed Animal', 'Pest Control']);
    await expectLater(
      repo.submitComplaint(
        'Please help',
        category: FeedbackCategory.beach,
        reason: ComplaintReason.pets,
      ),
      throwsArgumentError,
    );
    for (final pet in ComplaintReason.petTypes) {
      final complaint = await repo.submitComplaint(
        ' Please help ',
        category: FeedbackCategory.other,
        customCategory: ' Walkway ',
        reason: ComplaintReason.pets,
        petType: pet,
      );
      expect(complaint.followUpRequired, isTrue);
      expect(complaint.customCategory, 'Walkway');
      expect(complaint.petType, pet);
      final record = jsonDecode(disk.values.last) as Map;
      expect(record['reference'], complaint.id);
      expect(record['reason'], 'pets');
      expect(record['category'], 'Other');
      expect(record['petType'], pet);
      expect(record['followUpRequired'], isTrue);
    }
    final ordinary = repo.submitFeedback(
      SubmissionType.feedback,
      'Thanks',
      category: FeedbackCategory.security,
    );
    expect(ordinary.followUpRequired, isFalse);
    expect(ordinary.reason, isNull);
    expect(disk, hasLength(2));
    auth.dispose();
  });

  Future<void> tap(WidgetTester t, Finder f) async {
    await Scrollable.ensureVisible(t.element(f), alignment: 0.4);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets(
    'Services opens a direct form, acknowledges once, and shows the request in My requests',
    (t) async {
      await RequestCenter.instance.loadFor(resident.id);
      await t.pumpWidget(
        MaterialApp(
          home: const ServicesTab(),
          routes: {
            '/direct-request': (c) => DirectRequestScreen(
              service: ModalRoute.of(c)!.settings.arguments as AppService,
              resident: resident,
            ),
          },
        ),
      );
      await t.pumpAndSettle();
      for (final s in AppService.values) {
        expect(find.text(s.label), findsOneWidget);
      }
      await tap(t, find.text('Work Permit'));
      expect(find.text(resident.name), findsOneWidget);
      expect(find.text('Appointment Date'), findsNothing);
      await tap(t, find.text('Submit Request'));
      expect(find.text('Select an action.'), findsOneWidget);
      await tap(t, find.byType(DropdownButtonFormField<String>));
      await tap(t, find.text('Issue Work Permit').last);
      await tap(t, find.text('Submit Request'));
      expect(find.text('Request Submitted!'), findsOneWidget);
      expect(
        find.text('Your request has been submitted successfully.'),
        findsOneWidget,
      );
      await tap(t, find.text('Done'));
      expect(find.byType(ServicesTab), findsOneWidget);
      await tap(t, find.text('See all'));
      expect(find.byType(MyRequestsScreen), findsOneWidget);
      expect(find.text('Work Permit'), findsOneWidget);
      expect(find.text('Issue Work Permit'), findsOneWidget);
      expect(find.textContaining('APP-'), findsOneWidget);
    },
  );

  testWidgets('File a Complaint requires a reason and a Pets subtype', (
    t,
  ) async {
    final auth = MockAuthService()
      ..login(resident.phone, MockAuthService.demoPassword);
    final repo = SubmissionRepository(auth);
    await t.pumpWidget(
      MaterialApp(
        home: FeedbackScreen(
          resident: resident,
          repository: repo,
          initialType: SubmissionType.complaint,
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.byType(DropdownButtonFormField<FeedbackCategory>));
    await tap(t, find.text('Beach').last);
    await t.enterText(find.byType(TextFormField).last, 'Animal on the beach');
    await tap(t, find.text('Submit'));
    expect(find.text('Select a complaint reason.'), findsOneWidget);
    await tap(t, find.byType(DropdownButtonFormField<ComplaintReason>));
    await tap(t, find.text('Pets').last);
    await tap(t, find.text('Submit'));
    expect(find.text('Select a pet concern.'), findsOneWidget);
    await tap(t, find.byType(DropdownButtonFormField<String>));
    await tap(t, find.text('Unleashed Animal').last);
    await tap(t, find.text('Submit'));
    expect(find.text('Submission received'), findsOneWidget);
    expect(repo.feedback.single.followUpRequired, isTrue);
    auth.dispose();
  });
}
