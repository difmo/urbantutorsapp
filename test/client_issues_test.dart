import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData, Response;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/services/profile_update_service.dart';
import 'package:urbantutorsapp/utils/class_order.dart';
import 'package:urbantutorsapp/utils/form_check.dart';
import 'package:urbantutorsapp/utils/keyboard_closer.dart';
import 'package:urbantutorsapp/utils/max_hits_store.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

/// Stores pictures the way the live server does.
class _AgencyServer implements HttpClientAdapter {
  String? photo = 'public/old_photo.png';
  String? logo;
  int files = 0;

  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<Uint8List>? _, Future<void>? __) async {
    if (o.path.contains('tutorburo_profile_update')) {
      final data = o.data;
      final d = data is FormData
          ? {for (final f in data.fields) f.key: f.value}
          : data as Map;
      final p = (d['profile_picture'] ?? '').toString();
      photo = p.startsWith('data:')
          ? 'public/upload_${++files}.png'
          : (p.isEmpty ? null : p);
      final l = (d['agency_logo'] ?? '').toString();
      logo = l.startsWith('data:') || l.isEmpty ? null : l;
      return _json({
        'success': true,
        'data': 1,
        'message': 'Tutor Buro Profile Updated Successfully.'
      });
    }
    return _json({
      'success': true,
      'data': {
        'tutorburo_id': 7,
        'tutorburo_profile_id': 3,
        'profile_picture': photo,
        'agency_logo': logo,
      }
    });
  }

  ResponseBody _json(Object body) =>
      ResponseBody.fromString(jsonEncode(body), 200, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType]
      });

  @override
  void close({bool force = false}) {}
}

void main() {
  setUp(() {
    StorageService.resetCache();
    SharedPreferences.setMockInitialValues(
        {'auth_token': 'tok', 'role_id': 5, 'user_id': '7'});
  });

  test('classes run from the lowest to the highest', () {
    expect(
        sortedByClass([
          '10th',
          '9th',
          'JEE',
          '2nd',
          '1st',
          'Nursery',
          '12th',
          'LKG',
          'Class V'
        ], (s) => s),
        [
          'Nursery',
          'LKG',
          '1st',
          '2nd',
          'Class V',
          '9th',
          '10th',
          '12th',
          'JEE'
        ]);
  });

  test('subjects run from A to Z', () {
    expect(sortedBySubject(['Science', 'english', 'Maths'], (s) => s),
        ['english', 'Maths', 'Science']);
  });

  test('ticked items are listed in order, not in the order they were ticked',
      () {
    expect(
        labelsInOrder([3, 1], {1: '1st', 2: '2nd', 3: '3rd'}), ['1st', '3rd']);
    expect(labelsInOrder([9, 8], {}, fallback: {9: '10th', 8: '2nd'}),
        ['2nd', '10th']);
  });

  group('agency logo', () {
    late _AgencyServer server;
    setUp(() => ApiService.dio.httpClientAdapter = server = _AgencyServer());

    test('a new logo is stored and the photo is kept', () async {
      await ProfileUpdateService().updateAdminProfile({
        'profile_picture': 'public/old_photo.png',
        'agency_logo': 'data:image/png;base64,AAAA',
      });
      expect(server.photo, 'public/old_photo.png');
      expect(server.logo, 'public/upload_1.png');
    });

    test('a new logo and a new photo are both stored', () async {
      await ProfileUpdateService().updateAdminProfile({
        'profile_picture': 'data:image/png;base64,BBBB',
        'agency_logo': 'data:image/png;base64,AAAA',
      });
      expect(server.logo, 'public/upload_1.png');
      expect(server.photo, 'public/upload_2.png');
    });
  });

  test('max hits comes from this phone until the server returns it', () async {
    await MaxHitsStore.save(87, '3');
    final leads = <Map<String, dynamic>>[
      {'id': 87, 'lead_count': 0},
      {'id': 88, 'lead_count': 0},
      {'id': 87, 'max_hits': 2},
    ];
    await MaxHitsStore.fill(leads);
    expect(leads.map((l) => StudentLead.fromJson(l).leadCount), ['3', '', '2']);
  });

  testWidgets('a problem out of sight is scrolled to and explained',
      (tester) async {
    final key = GlobalKey<FormState>();
    final scroll = ScrollController(initialScrollOffset: 1500);
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          controller: scroll,
          child: Form(
            key: key,
            child: Column(children: [
              TextFormField(validator: (_) => 'Required'),
              const SizedBox(height: 2500),
            ]),
          ),
        ),
      ),
    ));
    expect(checkForm(key), isFalse);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(scroll.offset, lessThan(100));
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('the keyboard stays closed after choosing from a dropdown',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [KeyboardCloser()],
      home: Scaffold(
        body: Column(children: [
          const TextField(),
          DropdownButtonFormField<int>(
            items: const [DropdownMenuItem(value: 1, child: Text('1st'))],
            onChanged: (_) {},
            hint: const Text('Class'),
          ),
        ]),
      ),
    ));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('Class'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1st').last);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
