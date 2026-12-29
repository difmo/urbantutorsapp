import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:urbantutorsapp/services/notes_service.dart';

void main() {
  late Map<String, String> sent;

  http.Client client(String body, {int status = 200}) =>
      MockClient((req) async {
        sent = Uri.splitQueryString(req.body);
        return http.Response(body, status);
      });

  test('fetchClasses sends the selected board and content type', () async {
    final classes = await http.runWithClient(
      () => NotesService().fetchClasses(boardId: 2, type: 'pyq'),
      () => client(jsonEncode({
        'success': true,
        'data': [
          {'board_id': 2, 'class_id': 3, 'ClassName': 'Year 1', 'type': 'pyq'}
        ],
      })),
    );

    expect(sent['board_id'], '2');
    expect(sent['type'], 'pyq');
    expect(classes, hasLength(1));
  });

  test('"not found" responses (data: []) give an empty list', () async {
    final classes = await http.runWithClient(
      () => NotesService().fetchClasses(boardId: 9),
      () => client(jsonEncode(
          {'success': true, 'data': [], 'message': 'Class Data Not Found'})),
    );
    expect(classes, isEmpty);
  });

  test('non-JSON responses raise a readable error', () async {
    await expectLater(
      http.runWithClient(
        () => NotesService().fetchSubjects(classId: 1, boardId: 1),
        () => client('<html>oops</html>'),
      ),
      throwsA(isA<ApiException>()),
    );
  });

  test('PYQ never falls back to the unfiltered master list', () async {
    var calls = 0;
    final classes = await http.runWithClient(
      () => NotesService().fetchClasses(boardId: 8, type: 'pyq'),
      () => MockClient((req) async {
        calls++;
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }),
    );
    expect(classes, isEmpty);
    expect(calls, 1);
  });

  test('notes fall back to the master list when none are typed', () async {
    final classes = await http.runWithClient(
      () => NotesService().fetchClasses(boardId: 8),
      () => MockClient((req) async => http.Response(
          jsonEncode({
            'success': true,
            'data': req.url.path.endsWith('leadclassget')
                ? [
                    {'class_id': 92, 'ClassName': '10th'}
                  ]
                : []
          }),
          200)),
    );
    expect(classes, hasLength(1));
  });

  test('a server error is not reported as an empty list', () async {
    await expectLater(
      http.runWithClient(
        () => NotesService().fetchClasses(boardId: 1),
        () => client('{}', status: 500),
      ),
      throwsA(isA<ApiException>()),
    );
  });
}
