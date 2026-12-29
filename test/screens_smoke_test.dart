import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_screen.dart';
import 'package:urbantutorsapp/screens/admin/create_lead_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/student_profile_screen.dart';
import 'package:urbantutorsapp/screens/student/notes_screen.dart';
import 'package:urbantutorsapp/screens/student/search_tutor_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile_form.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/session.dart';

class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'offline'}), 200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType]
          });

  @override
  void close({bool force = false}) {}
}

/// Renders the large screens once, to catch build-time errors.
void main() {
  final screens = <String, Widget Function()>{
    'tutor profile form': () => const TutorProfileFormScreen(),
    'tutor profile': () => const TutorProfile(),
    'bureau profile': () => const AdminProfileScreen(),
    'create lead': () => const CreateLeadScreen(),
    'student profile': () => const StudentProfileScreen(),
    'search tutor': () => const SearchTutorScreen(),
    'notes': () => const NotesScreen(),
  };

  screens.forEach((name, build) {
    testWidgets('$name renders', (tester) async {
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      ApiService.dio.httpClientAdapter = _Offline();
      Get.testMode = true;
      Session.registerControllers();

      await tester.pumpWidget(GetMaterialApp(home: build()));
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      Get.reset();
    });
  });
}
