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
import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/services/api_service.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/utils/teaching_catalog.dart';

// Ids as on the live server: each board has its own classes, each class its own
// subjects.
const _classes = {
  8: {92: '10th', 93: '9th'},
  9: {82: '10th'},
};
const _subjects = {
  92: {549: 'Science', 550: 'Maths'},
  93: {554: 'Science', 555: 'Maths'},
  82: {499: 'Science', 500: 'Maths'},
};

/// The class/subject endpoints. The first [failures] requests get a 500.
http.Client _server({int failures = 0, void Function(int)? onConcurrency}) {
  var active = 0;
  return MockClient((req) async {
    onConcurrency?.call(++active);
    await Future<void>.delayed(const Duration(milliseconds: 1));
    active--;
    if (failures-- > 0) return http.Response('error', 500);
    final q = Uri.splitQueryString(req.body);
    final board = int.parse(q['board_id']!);
    if (req.url.path.endsWith('leadclassget')) {
      return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              for (final c in (_classes[board] ?? {}).entries)
                {'class_id': c.key, 'ClassName': c.value}
            ]
          }),
          200);
    }
    final cls = int.parse(q['class_id']!);
    final known = _classes[board]?.containsKey(cls) ?? false;
    return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            if (known)
              for (final s in _subjects[cls]!.entries)
                {'class_id': cls, 'subject_id': s.key, 'subjectname': s.value}
          ]
        }),
        200);
  });
}

Future<TeachingCatalog?> _load(List<int> boards, List<int> classes,
    {http.Client? server}) {
  // One shared client, as the app asks for a new one per request.
  final client = server ?? _server();
  return http.runWithClient(
    () => LeadMetaController()
        .loadTeachingCatalog(boardIds: boards, classIds: classes),
    () => client,
  );
}

List<String> _triples(Iterable rows) => [
      for (final r in rows)
        '${r['board_id']}-${r['class_id']}-${r['subject_id'] ?? 0}'
    ];

/// Answers every API call with a saved tutor profile and records updates.
class _ProfileApi implements HttpClientAdapter {
  _ProfileApi(this.profile);
  final Map<String, dynamic> profile;
  Map? update;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final data = options.data;
    if (data is Map && data.containsKey('teaching_details')) update = data;
    return ResponseBody.fromString(
        jsonEncode({'success': true, 'message': 'ok', 'data': profile}), 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('each subject is saved only under its own class and board', () async {
    final catalog = (await _load([8, 9], [92, 93, 82]))!;
    final rows = catalog.toTeachingDetails(
      userId: 1,
      selectedClasses: [92, 93, 82],
      selectedSubjects: [550, 554, 555, 500],
      boardNames: {8: 'CBSE', 9: 'ICSE'},
    );
    expect(_triples(rows), ['8-92-550', '8-93-554', '8-93-555', '9-82-500']);
    expect(rows.first['board_name'], 'CBSE');
    expect(rows.first['class_name'], '10th');
    // Per-row subject lists only name the subjects of that class.
    expect(rows.first['subject_ids'], '550');
    expect(rows[1]['subject_ids'], '554,555');
  });

  test('the id lists survive a server that pairs them by position', () async {
    final catalog = (await _load([8, 9], [92, 93, 82]))!;
    final rows = catalog.toTeachingDetails(
      userId: 1,
      selectedClasses: [82, 93, 92],
      selectedSubjects: [500, 554, 555, 550],
      boardNames: const {},
    );
    final boards = rowIds(rows, 'board_id');
    final classes = rowIds(rows, 'class_id');
    final subjects = rowIds(rows, 'subject_id');
    expect([
      for (var i = 0; i < boards.length; i++)
        '${boards[i]}-${classes[i]}-${subjects[i]}'
    ], [
      '8-92-550',
      '8-93-554',
      '8-93-555',
      '9-82-500'
    ]);
  });

  test('a class with no selected subject is reported', () async {
    final catalog = (await _load([8, 9], [92, 93, 82]))!;
    expect(
        catalog.classesWithoutSubject([92, 93, 82], [550, 500],
            boardNames: {8: 'CBSE', 9: 'IB'}),
        ['9th - CBSE']);
  });

  test('a class without a selected subject is kept, without a subject',
      () async {
    final catalog = (await _load([8], [92, 93]))!;
    final rows = catalog.toTeachingDetails(
        userId: 1,
        selectedClasses: [92, 93],
        selectedSubjects: [550],
        boardNames: const {});
    expect(_triples(rows), ['8-92-550', '8-93-0']);
  });

  test('removing a class or board drops its subjects', () async {
    final classes = [92, 82];
    final subjects = [550, 555, 500]; // 555 is 9th, which isn't selected
    final catalog = (await _load([8], classes))!;
    catalog.prune(
        selectedBoards: [8],
        selectedClasses: classes,
        selectedSubjects: subjects);
    expect(classes, [92]);
    expect(subjects, [550]);
  });

  test('a selection changed while loading is left alone', () async {
    final classes = [92, 93];
    final subjects = [550, 555];
    final catalog = (await _load([8], [92]))!;
    catalog.prune(
        selectedBoards: [8],
        selectedClasses: classes,
        selectedSubjects: subjects);
    expect(classes, [92, 93]);
    expect(subjects, [550, 555]);
  });

  test('a board with no selected class is reported', () async {
    final catalog = (await _load([8, 9], [92]))!;
    expect(catalog.boardsWithoutClass([92]), [9]);
  });

  test('subjects are loaded one request at a time, retrying 500s', () async {
    var most = 0;
    final catalog = await _load([8, 9], [92, 93, 82],
        server: _server(
            failures: 2, onConcurrency: (n) => most = n > most ? n : most));
    expect(most, 1);
    expect(catalog!.subjects, hasLength(6));
  });

  test('a failed load gives no catalog instead of a partial one', () async {
    expect(await _load([8], [92], server: _server(failures: 99)), isNull);
  });

  test('labels tell same-named classes and subjects apart', () async {
    final catalog = (await _load([8, 9], [92, 82]))!;
    final classes = classLabels(catalog.classes,
        boardNames: {8: 'CBSE', 9: 'ICSE'}, showBoard: true);
    expect(classes[92], '10th - CBSE');
    final subjects = subjectLabels(catalog.subjects, classLabels: classes);
    expect(subjects[550], 'Maths (10th - CBSE)');
    expect(subjects[500], 'Maths (10th - ICSE)');
  });

  test('a subject shows its class even when only one is selected', () async {
    final catalog = (await _load([8], [92]))!;
    final classes =
        classLabels(catalog.classes, boardNames: {8: 'CBSE'}, showBoard: false);
    expect(subjectLabels(catalog.subjects, classLabels: classes)[550],
        'Maths (10th)');
  });

  test('a student keeps the same subject when the class changes', () async {
    Future<int?> pick(int current, String name) => http.runWithClient(
        () => LeadMetaController().subjectForClass(
            boardId: 8, classId: 93, currentId: current, name: name),
        _server);
    expect(await pick(550, 'Maths'), 555);
    expect(await pick(554, 'Science'), 554);
    expect(await pick(550, ''), isNull);
  });

  test('flat id lists from the server are not turned into made-up pairs', () {
    final p = TutorProfileData.fromJson({
      'teaching_details': [
        {'board_id': 8, 'class_id': 92, 'subject_id': 550}
      ],
      'class_id': [92, 93],
      'subject_id': [550, 555],
    });
    expect(_triples(p.teachingDetails.map((e) => e.toJson())),
        ['8-92-550', 'null-93-0', 'null-null-555']);
  });

  testWidgets('saving the profile sends matching rows and drops stale ones',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 8000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    final api = _ProfileApi({
      'id': 7,
      'teacher_name': 'Asha',
      'email': 'asha@example.com',
      'mobile': '9999999999',
      'location': 'Delhi',
      'experience_years': 3,
      'qualification': 'B.Ed',
      'pincode': '110001',
      'mode': 'Online',
      'min_amount': 300,
      'max_amount': 500,
      'profile_status': 2,
      // What the old code saved: 10th/Maths repeated under the wrong board,
      // and a subject of a class that isn't selected.
      'teaching_details': [
        {'board_id': 8, 'class_id': 92, 'subject_id': 550},
        {'board_id': 9, 'class_id': 92, 'subject_id': 550},
        {'board_id': 9, 'class_id': 82, 'subject_id': 500},
        {'board_id': 8, 'class_id': 92, 'subject_id': 555},
      ],
    });
    ApiService.dio.httpClientAdapter = api;

    await http.runWithClient(() async {
      await StorageService.saveUserId(7);
      await StorageService.saveToken('test-token');
      // Removed earlier; must not come back from this phone's copy.
      await StorageService.saveTeachingDetails([
        {'board_id': 8, 'class_id': 93, 'subject_id': 554}
      ]);
      Session.registerControllers();
      await tester.pumpWidget(const GetMaterialApp(home: TutorProfile()));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // No board names in this mock, so the class alone is shown.
      expect(find.text('Maths (10th)'), findsNWidgets(2));
      final save = find.text('Save Changes');
      await tester.ensureVisible(save);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(save);
      // Long enough for the success messages to close again.
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }, _server);

    expect(api.update, isNotNull);
    expect(_triples(api.update!['teaching_details'] as List),
        ['8-92-550', '9-82-500']);
    expect(api.update!['subject_id'], [550, 500]);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    Get.reset();
  });
}
