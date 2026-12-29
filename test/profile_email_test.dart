import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/models/profile_modals/admin_profile_response_modal.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_screen.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/email_utils.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class _Api implements HttpClientAdapter {
  _Api(this.profile);
  final Map<String, dynamic> profile;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(
          jsonEncode({'success': true, 'message': 'ok', 'data': profile}), 200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType]
          });

  @override
  void close({bool force = false}) {}
}

void main() {
  test('only real addresses count as email', () {
    expect(isValidEmail('a.b+c@mail.example.co.in'), isTrue);
    for (final bad in [null, '', 'null', '9000000000', 'a@b', 'a b@c.com']) {
      expect(isValidEmail(bad), isFalse, reason: '$bad');
    }
    expect(validateEmail(''), 'Email is required');
    expect(validateEmail('9000000000'), 'Enter a valid email');
    expect(validateEmail(' a@example.com '), isNull);
  });

  test('bureau: a number in the email column becomes the phone, not the email',
      () {
    final p =
        AdminProfileData.fromJson({'name': 'Test', 'email': '9000000000'});
    expect(p.email, isNull);
    expect(p.phone, '9000000000');
  });

  test('bureau: the real address wins over a number', () {
    final p = AdminProfileData.fromJson({
      'email': '9000000000',
      'tutor_bureau_email': 'bureau@example.com',
      'phone': '9111111111',
    });
    expect(p.email, 'bureau@example.com');
    expect(p.phone, '9111111111');
  });

  test('tutor: a number is not an email', () {
    expect(TutorProfileData.fromJson({'email': '9000000000'}).email, isNull);
    expect(TutorProfileData.fromJson({'email': 't@example.com'}).email,
        't@example.com');
  });

  Future<List<String>> bureauFields(
      WidgetTester tester, Map<String, dynamic> profile) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    // Saved on the phone by an older version of the app.
    SharedPreferences.setMockInitialValues(
        {'user_email': '9000000000', 'email': '9000000000'});
    StorageService.resetCache();
    Get.testMode = true;
    ApiService.dio.httpClientAdapter = _Api(profile);
    await StorageService.saveToken('test-token');
    Session.registerControllers();
    await tester.pumpWidget(const GetMaterialApp(home: AdminProfileScreen()));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    String text(String label) => tester
        .widget<TextFormField>(find.widgetWithText(TextFormField, label))
        .controller!
        .text;
    final result = [text('Phone Number'), text('Email')];
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    Get.reset();
    return result;
  }

  testWidgets('bureau profile leaves Email empty instead of showing the number',
      (tester) async {
    expect(
        await bureauFields(tester, {
          'tutorburo_id': 1,
          'full_name': 'Test',
          'email': '9000000000',
          'tutorburo_profile_status': 2,
        }),
        ['9000000000', '']);
  });

  testWidgets('bureau profile shows the saved email address', (tester) async {
    expect(
        await bureauFields(tester, {
          'tutorburo_id': 1,
          'full_name': 'Test',
          'phone': '9000000000',
          'email': '9000000000',
          'tutor_bureau_email': 'bureau@example.com',
          'tutorburo_profile_status': 2,
        }),
        ['9000000000', 'bureau@example.com']);
  });
}
