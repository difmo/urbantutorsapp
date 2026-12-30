import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/session_watcher.dart';

class _Server implements HttpClientAdapter {
  int status = 200;
  Map<String, dynamic> body = {'success': true, 'data': {}};
  bool offline = false;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.path.contains('user_profile')) calls++;
    if (offline) {
      throw DioException(
          requestOptions: options, type: DioExceptionType.connectionError);
    }
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }

  @override
  void close({bool force = false}) {}
}

const _rejected = {
  'success': false,
  'message': 'Token has expired or is invalid.',
  'data': [],
};

void main() {
  late _Server server;

  Future<void> open(WidgetTester tester, {bool loggedIn = true}) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('razorpay_flutter'), (call) async => null);
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues(loggedIn
        ? {'auth_token': 'tok', 'role_id': 2, 'user_id': '7'}
        : <String, Object>{});
    server = _Server();
    ApiService.dio.httpClientAdapter = server;
    await tester.pumpWidget(GetMaterialApp(
      builder: (_, child) => SessionWatcher(child: child!),
      home: const Scaffold(body: Text('Dashboard')),
    ));
    await tester.pump();
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await wait(tester, 6);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await Get.deleteAll(force: true);
  }

  testWidgets('a deleted user is logged out while idle, and data is cleared',
      (tester) async {
    await open(tester);
    await wait(tester, 31);
    expect(find.text('Dashboard'), findsOneWidget); // still valid

    server
      ..status = 401
      ..body = _rejected;
    await wait(tester, 31);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
    expect(await StorageService.getToken(), isNull);

    // Nothing left to check once logged out.
    final calls = server.calls;
    await wait(tester, 61);
    expect(server.calls, calls);
    await close(tester);
  });

  testWidgets('a deleted user is logged out as soon as the app is reopened',
      (tester) async {
    await open(tester);
    server
      ..status = 401
      ..body = _rejected;
    final binding = tester.binding;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await wait(tester, 65);
    expect(server.calls, 0); // no checks in the background
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await wait(tester, 2);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('"User not found" also logs out, with a clear message',
      (tester) async {
    await open(tester);
    server
      ..status = 404
      ..body = {'success': false, 'message': 'User not found.'};
    await wait(tester, 31);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.textContaining('no longer active'), findsOneWidget);
    await close(tester);
  });

  testWidgets('offline, server errors and a missing profile do not log out',
      (tester) async {
    await open(tester);
    server.offline = true;
    await wait(tester, 31);
    server
      ..offline = false
      ..status = 500
      ..body = {'success': false, 'message': 'Server Error'};
    await wait(tester, 31);
    for (final message in [
      'Tutor Bureau Profile Not Found.',
      'User Profile Not Found.',
    ]) {
      server
        ..status = 200
        ..body = {'success': false, 'message': message};
      await wait(tester, 31);
    }
    expect(server.calls, greaterThanOrEqualTo(4));
    expect(find.text('Dashboard'), findsOneWidget);
    expect(await StorageService.getToken(), 'tok');
    await close(tester);
  });

  testWidgets('a late reply for an old login does not log out the new one',
      (tester) async {
    await open(tester);
    await Session.expire(token: 'old-token');
    await tester.pump();
    expect(find.text('Dashboard'), findsOneWidget);
    expect(await StorageService.getToken(), 'tok');
    await close(tester);
  });
}
