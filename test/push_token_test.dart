import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/services/auth_service.dart';
import 'package:urbantutorsapp/services/push_token_service.dart';

class _Capture implements HttpClientAdapter {
  FormData? form;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    form = options.data as FormData;
    return ResponseBody.fromString(
        jsonEncode({'success': false, 'message': 'no'}), 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String> sentToken(String? token) async {
    SharedPreferences.setMockInitialValues({});
    final adapter = _Capture();
    ApiService.dio.httpClientAdapter = adapter;
    await AuthService().verifyOtp(
        mobile: '9999999999',
        otp: '000000',
        name: '',
        roleId: '3',
        firebaseToken: token);
    return adapter.form!.fields
        .firstWhere((f) => f.key == 'firebase_token')
        .value;
  }

  test('login sends the real push token', () async {
    expect(await sentToken('real-device-token'), 'real-device-token');
  });

  test('login still works without a push token', () async {
    expect(await sentToken(null), AuthService.noPushToken);
  });

  test('a missing Firebase setup gives null instead of throwing', () async {
    expect(await PushTokenService.getToken(), isNull);
  });
}
