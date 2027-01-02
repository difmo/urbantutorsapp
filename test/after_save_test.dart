import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData, Response;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/screens/admin/admin_pending_screen.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_screen.dart';
import 'package:urbantutorsapp/screens/admin/create_lead_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/student_profile_screen.dart';
import 'package:urbantutorsapp/screens/student/student_dashboard.dart';
import 'package:urbantutorsapp/screens/tutor/teacher_pending_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

/// Like the live server: any profile update puts the account under
/// verification, and the agency message says "Tutor Buro".
class _Server implements HttpClientAdapter {
  _Server({this.newAccount = false});
  final bool newAccount;
  int status = 2;
  int updates = 0;

  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<Uint8List>? _, Future<void>? __) async {
    Object data = [];
    var message = 'ok';
    if (o.path.contains('profile_update')) {
      updates++;
      status = 1;
      data = 1;
      message = 'Tutor Buro Profile Updated Successfully.';
    } else if (newAccount && o.path.contains('user_profile')) {
      data = {'id': 7, 'name': 'Asha', 'profile_status': 2};
    } else if (o.path.contains('user_profile')) {
      data = {
        'id': 7,
        'tutorburo_id': 7,
        'tutorburo_profile_id': 3,
        'name': 'Asha',
        'full_name': 'Asha',
        'student_name': 'Asha',
        'teacher_name': 'Asha',
        'tutorburo_name': 'Asha',
        'agency_name': 'Asha Tuitions',
        'year_in_bussiness': '5',
        'email': 'asha@example.com',
        'mobile': '9999999999',
        'phone': '9999999999',
        'location': 'Delhi',
        'state': 'Delhi',
        'pincode': '110001',
        'latitude': '28.6',
        'longitude': '77.2',
        'account_holder_name': 'Asha',
        'bank_name': 'SBI',
        'account_number': '123456789012',
        'ifsc_code': 'SBIN0001234',
        'board_id': 8,
        'board_name': 'CBSE',
        'course_id': 92,
        'course_name': '10th',
        'subject_id': 550,
        'subject_name': 'Maths',
        'price': '500',
        'experience_years': 3,
        'qualification': 'B.Ed',
        'mode': 'Online',
        'min_amount': 300,
        'max_amount': 500,
        'profile_status': status,
        'tutorburo_profile_status': status,
        'teaching_details': [
          {'board_id': 8, 'class_id': 92, 'subject_id': 550},
        ],
      };
    } else if (o.path.contains('master_data')) {
      data = {
        'board_Lead': [
          {'board_Id': 8, 'board_lable': 'CBSE'}
        ],
      };
    } else if (o.path.contains('my_coins')) {
      data = <String, dynamic>{};
    }
    return ResponseBody.fromString(
        jsonEncode({'success': true, 'message': message, 'data': data}), 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

http.Client _lists() => MockClient((r) async {
      final data = r.url.path.contains('class')
          ? [
              {'class_id': 92, 'ClassName': '10th', 'board_id': 8}
            ]
          : [
              {
                'subject_id': 550,
                'subjectname': 'Maths',
                'class_id': 92,
                'board_id': 8
              }
            ];
      return http.Response(jsonEncode({'success': true, 'data': data}), 200);
    });

void main() {
  Future<void> check(
      WidgetTester tester, int role, Widget screen, Type landsOn) async {
    tester.view.physicalSize = const Size(1200, 8000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    final server = _Server();
    ApiService.dio.httpClientAdapter = server;
    final seen = <String>{};
    Future<void> run(int ticks) async {
      for (var i = 0; i < ticks; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        for (final t in tester.widgetList<Text>(find.byType(Text))) {
          if (t.data != null) seen.add(t.data!);
        }
      }
    }

    await http.runWithClient(() async {
      await StorageService.saveUserId(7);
      await StorageService.saveToken('test-token');
      await StorageService.saveRoleId(role);
      await StorageService.saveIsProfileStatus(2);
      Session.registerControllers();
      await tester.pumpWidget(GetMaterialApp(home: screen));
      await run(40);
      final save = find.text('Save Changes');
      await tester.ensureVisible(save);
      await run(5);
      await tester.tap(save);
      await run(60);
    }, _lists);

    expect(server.updates, 1, reason: 'texts seen: $seen');
    expect(find.byType(landsOn), findsOneWidget, reason: 'texts: $seen');
    expect(find.byType(screen.runtimeType), findsNothing);
    expect(seen.where((t) => t.toLowerCase().contains('buro')), isEmpty);
    expect(seen.any((t) => t.contains('updated successfully')), isTrue,
        reason: 'texts: $seen');
    // Nothing is left behind it that could swallow the phone's Back button.
    expect(Get.key.currentState!.canPop(), isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
    Get.reset();
  }

  testWidgets('a tutor goes to verification after an edit',
      (t) => check(t, 2, const TutorProfile(), TeacherPendingScreen));
  testWidgets('a parent goes back to the dashboard after an edit',
      (t) => check(t, 3, const StudentProfileScreen(), StudentDashboardScreen));
  testWidgets('an agency goes to verification after an edit',
      (t) => check(t, 5, const AdminProfileScreen(), AdminPendingScreen));

  testWidgets('a new parent sees their number and no errors yet',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 8000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    ApiService.dio.httpClientAdapter = _Server(newAccount: true);
    await http.runWithClient(() async {
      await StorageService.saveUserId(7);
      await StorageService.saveToken('test-token');
      await StorageService.saveRoleId(3);
      await StorageService.saveUserPhone('5550001111');
      Session.registerControllers();
      await tester.pumpWidget(
          const GetMaterialApp(home: StudentProfileScreen()));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }, _lists);
    expect(find.text('5550001111'), findsOneWidget);
    expect(find.textContaining('Please select'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
    Get.reset();
  });

  testWidgets('max hits has to be chosen, it is never assumed to be 1',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 8000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    ApiService.dio.httpClientAdapter = _Server();
    await http.runWithClient(() async {
      await StorageService.saveUserId(7);
      await StorageService.saveToken('test-token');
      await StorageService.saveRoleId(5);
      Session.registerControllers();
      await tester
          .pumpWidget(const GetMaterialApp(home: CreateLeadScreen()));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.text('Submit Lead'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }, _lists);
    expect(find.text('Choose Max Hits'), findsOneWidget);
    // Let the message at the bottom close.
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
    Get.reset();
  });
}
