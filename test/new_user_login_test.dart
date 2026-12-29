import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/screens/auth/otp_screen.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

const _noName = {
  'success': false,
  'message': 'An error occurred.',
  'data': {
    'error': "SQLSTATE[23000]: Integrity constraint violation: 1048 Column "
        "'name' cannot be null (SQL: insert into `users` ...)"
  },
};

/// Answers verify_otp with [replies] in order, and accepts send_otp.
class _AuthApi implements HttpClientAdapter {
  _AuthApi(this.replies);
  final List<Map<String, dynamic>> replies;
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    Map<String, dynamic> body = {'success': true, 'data': {}};
    var status = 200;
    final path = options.path;
    if (path.contains('otp')) {
      final fields = Map.fromEntries((options.data as FormData).fields);
      final verify = path.contains('verify');
      calls.add('${verify ? 'verify' : 'send'}:${fields['name'] ?? ''}');
      if (verify) {
        body = replies.removeAt(0);
        status = body['success'] == true ? 200 : 400;
      }
    }
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  Future<_AuthApi> verify(
      WidgetTester tester, List<Map<String, dynamic>> replies) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    final api = _AuthApi(replies);
    ApiService.dio.httpClientAdapter = api;
    // Left behind by whoever used this phone before.
    await StorageService.saveUserName('Previous Person');
    Session.registerControllers();

    await tester.pumpWidget(GetMaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const OTPScreen(
                    phone: '9999999999',
                    role: 'tutor',
                    roleId: 3,
                    otp: '',
                    name: ''),
              ),
            ),
            child: const Text('number page'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('number page'));
    await _settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '482915');
    await _settle(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    // Without Firebase the push token lookup only gives up after a while.
    for (var i = 0; i < 100 && api.calls.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await _settle(tester);
    return api;
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    Get.reset();
  }

  Future<void> enterName(WidgetTester tester, String name) async {
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'), name);
    await tester.tap(find.text('Create account'));
    await _settle(tester);
  }

  testWidgets('a new number is asked for a name, then verified with it',
      (tester) async {
    final api = await verify(tester, [
      _noName,
      {
        'success': true,
        'message': 'ok',
        'data': {
          'token': 't',
          'user_data': {
            'id': 5,
            'name': 'Asha',
            'mobile': '9999999999',
            'profile_status': 1,
            'roles': [
              {'role_id': 3, 'role_name': 'tutor'}
            ]
          }
        }
      },
    ]);
    // The previous user's name must not be sent.
    expect(api.calls, ['verify:']);
    expect(find.textContaining("doesn't have an account yet"), findsOneWidget);
    expect(find.textContaining('SQLSTATE'), findsNothing);

    await enterName(tester, '');
    expect(find.text('Please enter your name'), findsOneWidget);
    expect(api.calls, hasLength(1));

    await enterName(tester, 'Asha');
    expect(api.calls, ['verify:', 'verify:Asha']);
    expect(find.byType(OTPScreen), findsNothing);
    await finish(tester);
  });

  testWidgets('if the code was used up, a new one is sent and the name kept',
      (tester) async {
    final api = await verify(tester, [
      _noName,
      {'success': false, 'message': 'Invalid OTP'},
    ]);
    await enterName(tester, 'Asha');
    expect(api.calls, ['verify:', 'verify:Asha', 'send:Asha']);
    expect(find.textContaining('Enter the new code'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('"Use a different number" goes back to the number page',
      (tester) async {
    final api = await verify(tester, [_noName]);
    await tester.tap(find.text('Use a different number'));
    await _settle(tester);
    expect(find.text('number page'), findsOneWidget);
    expect(api.calls, ['verify:']);
    await finish(tester);
  });

  testWidgets('a wrong code does not open the sign-up sheet', (tester) async {
    await verify(tester, [
      {'success': false, 'message': 'Invalid OTP'}
    ]);
    expect(find.text('Invalid OTP'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);
    await finish(tester);
  });
}
