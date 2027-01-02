import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:urbantutorsapp/utils/class_order.dart';
import 'package:urbantutorsapp/models/notes_models.dart';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:urbantutorsapp/utils/api_config.dart';

// Define BASE_URL for image URL construction
String get baseUrl => ApiConfig.serverHost;

class NotesService {
  static String get _classesUrl => ApiConfig.fullGetClassesNotesUrl;
  static String get _subjectsUrl => ApiConfig.fullGetSubjectsUrl;
  static String get _chaptersUrl => ApiConfig.fullGetChapterUrl;
  static String get _detailUrl => ApiConfig.fullGetChapterDetailsUrl;

  final String? token; // optional bearer
  NotesService({this.token});

  Map<String, String> _headers({bool form = true}) {
    final h = <String, String>{
      'Accept': 'application/json',
      if (form) 'Content-Type': 'application/x-www-form-urlencoded',
    };
    if (token != null && token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  Future<http.Response> _post(String url, Map<String, String> body) async {
    try {
      return await http
          .post(Uri.parse(url), headers: _headers(), body: body)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException(
          'The server is taking too long to respond. Please try again.');
    } on SocketException {
      throw const ApiException(
          'No internet connection. Please check your network and try again.');
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) return body;
    } on FormatException {
      // fall through
    }
    throw const ApiException(
        'Unexpected response from server. Please try again later.');
  }

  // Tiny debug
  void _dbg(String msg) {
    if (kDebugMode) debugPrint('[NOTES] $msg');
  }

  /// Posts [body] and returns the `data` list. Throws [ApiException] when the
  /// request fails, so a server problem is never mistaken for "no content".
  Future<List<T>> _fetchList<T>(
    String url,
    Map<String, String> body,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    _dbg('POST $url body=$body');
    final res = await _post(url, body);
    _dbg('status=${res.statusCode} body=${res.body}');
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
          'Could not load content (${res.statusCode}). Please try again.');
    }
    final data = _decode(res)['data'];
    if (data is! List) return [];
    return data.map((e) => fromJson(e as Map<String, dynamic>)).toList();
  }

  /// The typed endpoints respect the Note/PYQ filter. Some boards have no typed
  /// entries for notes, so notes (only) fall back to the unfiltered master list.
  Future<List<T>> _typedWithFallback<T>({
    required String type,
    required Future<List<T>> Function() typed,
    required Future<List<T>> Function() master,
  }) async {
    if (type != 'Note') return typed();

    ApiException? failure;
    try {
      final list = await typed();
      if (list.isNotEmpty) return list;
    } on ApiException catch (e) {
      failure = e;
    }
    try {
      final list = await master();
      if (list.isNotEmpty) return list;
    } on ApiException catch (e) {
      _dbg('master list error: $e');
    }
    if (failure != null) throw failure;
    return [];
  }

  Future<List<NotesClass>> fetchClasses(
          {required int boardId, String type = 'Note'}) async =>
      sortedByClass(await _typedWithFallback(
        type: type,
        typed: () => _fetchList(_classesUrl,
            {'board_id': '$boardId', 'type': type}, NotesClass.fromJson),
        master: () => _fetchList(ApiConfig.fullLeadClassGetUrl,
            {'board_id': '$boardId'}, NotesClass.fromJson),
      ), (c) => c.className);

  Future<List<NotesSubject>> fetchSubjects({
    required int boardId,
    required int classId,
    String type = 'Note',
  }) async =>
      sortedBySubject(await _typedWithFallback(
        type: type,
        typed: () => _fetchList(_subjectsUrl,
            {'class_id': '$classId', 'type': type}, NotesSubject.fromJson),
        master: () => _fetchList(
            ApiConfig.fullLeadGetSubjectsUrl,
            {'board_id': '$boardId', 'class_id': '$classId'},
            NotesSubject.fromJson),
      ), (s) => s.subjectName);

  Future<List<NotesChapter>> fetchChapters({
    required int subjectId,
    int? boardId,
    int? classId,
    String type = 'Note',
  }) =>
      _fetchList(
        _chaptersUrl,
        {
          'subject_id': '$subjectId',
          'type': type,
          if (boardId != null) 'board_id': '$boardId',
          if (classId != null) 'class_id': '$classId',
        },
        NotesChapter.fromJson,
      );

  Future<ChapterDetails> fetchChapterDetails(
      {required int chapterId, String type = 'Note'}) async {
    _dbg('POST $_detailUrl body={chapter_id:$chapterId,type:$type}');
    final res = await _post(_detailUrl, {
      'chapter_id': '$chapterId',
      'type': type,
    });
    _dbg('details status=${res.statusCode} body=${res.body}');
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Could not load content (${res.statusCode}). Please try again.');
    }
    final map = _decode(res);
    final data = map['data'];
    if (data is! Map<String, dynamic>) {
      // e.g. {"success":true,"data":[],"message":"Chapter Id Not Found"}
      throw const ApiException(
          'No content has been added for this chapter yet.');
    }
    return ChapterDetails.fromJson(data);
  }

  // Build full image URL safely
  static String buildImageUrl(String path) {
    if (baseUrl.isEmpty || path.isEmpty) return '';
    final fullPath = 'public/admin/uploads/chapter_details/$path';
    final uri = Uri.parse(baseUrl.endsWith('/')
        ? baseUrl + Uri.encodeComponent(fullPath)
        : '$baseUrl/${Uri.encodeComponent(fullPath)}');
    return uri.toString();
  }
}
