import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';
import 'package:urbantutorsapp/screens/controllers/lead_meta_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile_form.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

// Ids as on the live server.
const _classes = {
  8: {92: '10th', 93: '9th'},
  9: {82: '10th'},
};
const _subjects = {
  92: {549: 'Science', 550: 'Maths'},
  93: {554: 'Science', 555: 'Maths'},
  82: {499: 'Science', 500: 'Maths'},
};

/// Class and subject lists. Like the live server, fails requests that overlap.
http.Client _server() {
  var active = 0;
  return MockClient((req) async {
    active++;
    final overlapping = active > 1;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    active--;
    if (overlapping) return http.Response('error', 500);
    final q = Uri.splitQueryString(req.body);
    final data = req.url.path.endsWith('leadclassget')
        ? [
            for (final c in _classes[int.parse(q['board_id']!)]!.entries)
              {'class_id': c.key, 'ClassName': c.value}
          ]
        : [
            for (final s in _subjects[int.parse(q['class_id']!)]!.entries)
              {
                'class_id': int.parse(q['class_id']!),
                'subject_id': s.key,
                'subjectname': s.value
              }
          ];
    return http.Response(jsonEncode({'success': true, 'data': data}), 200);
  });
}

class _Api implements HttpClientAdapter {
  _Api(this.profileStatus);
  final int profileStatus;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final data = options.path.contains('master_data')
        ? {
            'board_Lead': [
              {'board_Id': 8, 'board_lable': 'CBSE'},
              {'board_Id': 9, 'board_lable': 'ICSE'},
            ]
          }
        : {
            'id': 7,
            'teacher_name': 'Asha',
            'profile_status': profileStatus,
            'teaching_details': [
              for (final b in _classes.entries)
                for (final c in b.value.keys)
                  for (final s in _subjects[c]!.keys)
                    {'board_id': b.key, 'class_id': c, 'subject_id': s}
            ],
          };
    return ResponseBody.fromString(
        jsonEncode({'success': true, 'message': 'ok', 'data': data}), 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

const _boardNames = ['CBSE', 'ICSE'];
const _classNames = ['10th - CBSE', '9th - CBSE', '10th - ICSE'];
const _subjectNames = [
  'Science (10th - CBSE)',
  'Maths (10th - CBSE)',
  'Science (9th - CBSE)',
  'Maths (9th - CBSE)',
  'Science (10th - ICSE)',
  'Maths (10th - ICSE)',
];

void _expectAllShown() {
  for (final n in [..._boardNames, ..._classNames, ..._subjectNames]) {
    expect(find.text(n), findsOneWidget, reason: n);
  }
}

Future<void> _settle(WidgetTester tester, [int steps = 60]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Runs [body] on [screen], opened by a tutor who saved everything.
Future<void> _withScreen(WidgetTester tester, Widget screen, int status,
    Future<void> Function() body) async {
  tester.view.physicalSize = const Size(1200, 8000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  StorageService.resetCache();
  Get.testMode = true;
  ApiService.dio.httpClientAdapter = _Api(status);
  final server = _server();
  await http.runWithClient(() async {
    await StorageService.saveUserId(7);
    await StorageService.saveToken('test-token');
    Session.registerControllers();
    await tester.pumpWidget(GetMaterialApp(home: screen));
    await _settle(tester);
    await body();
  }, () => server);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
  Get.reset();
}

Future<void> _cancelPicker(WidgetTester tester, String tile,
    {String button = 'Cancel'}) async {
  await tester.ensureVisible(find.text(tile));
  await tester.tap(find.text(tile));
  await _settle(tester, 30);
  await tester.tap(find.text(button));
  await _settle(tester, 30);
}

void main() {
  testWidgets('the profile shows every saved board, class and subject',
      (tester) => _withScreen(
          tester, const TutorProfile(), 2, () async => _expectAllShown()));

  for (final tile in ['Boards', 'Classes', 'Subjects']) {
    testWidgets('cancelling the $tile picker keeps the selection',
        (tester) => _withScreen(tester, const TutorProfile(), 2, () async {
              await _cancelPicker(tester, tile);
              _expectAllShown();
            }));
  }

  testWidgets('cancelling a picker in the first-time form keeps the selection',
      (tester) => _withScreen(tester, const TutorProfileFormScreen(), 0,
              () async {
            _expectAllShown();
            await _cancelPicker(tester, 'Subjects you Teach',
                button: 'CANCEL');
            _expectAllShown();
          }));

  testWidgets('a master data refresh does not undo an unsaved change',
      (tester) => _withScreen(tester, const TutorProfile(), 2, () async {
            await tester.ensureVisible(find.text('Subjects'));
            await tester.tap(find.text('Subjects'));
            await _settle(tester, 30);
            await tester.tap(find.descendant(
                of: find.byType(CheckboxListTile),
                matching: find.text('Maths (10th - ICSE)')));
            await tester.pump();
            await tester.tap(find.text('Apply'));
            await _settle(tester, 30);
            expect(find.text('Maths (10th - ICSE)'), findsNothing);
            unawaited(Get.find<MasterDataController>().fetchMasterData());
            await _settle(tester);
            expect(find.text('Maths (10th - ICSE)'), findsNothing);
            expect(find.text('Science (10th - ICSE)'), findsOneWidget);
          }));

  testWidgets('the loading dialog closes while a message is showing',
      (tester) => _withScreen(tester, const TutorProfile(), 2, () async {
            Get.snackbar('Notice', 'Still on screen',
                duration: const Duration(seconds: 20));
            await _settle(tester, 10);
            await tester.tap(find.text('Subjects'));
            await _settle(tester, 30);
            expect(find.text('Loading subjects...'), findsNothing);
            expect(find.text('Select Subjects'), findsOneWidget);
            await _settle(tester, 200);
          }));

  test('overlapping catalog loads do not hit the server in parallel',
      () async {
    final server = _server();
    final results = await http.runWithClient(() {
      final c = LeadMetaController();
      return Future.wait([
        for (var i = 0; i < 4; i++)
          c.loadTeachingCatalog(boardIds: [8, 9], classIds: [92, 93, 82])
      ]);
    }, () => server);
    for (final r in results) {
      expect(r?.subjects, hasLength(6));
    }
  });

  test('a subject name is never used as the board name', () {
    final once = TeachingDetails.fromJson(
        {'board_id': 8, 'class_id': 92, 'subject_id': 550, 'name': 'Maths'});
    expect(once.boardName, isNull);
    final again = TeachingDetails.fromJson(once.toJson());
    expect(again.boardName, isNull);
    expect(again.subjectName, 'Maths');
    expect(TeachingDetails.fromJson({'board_label': 'CBSE'}).boardName, 'CBSE');
  });
}
