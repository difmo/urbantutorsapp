import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:http/http.dart' as http;
import 'package:urbantutorsapp/models/notes_models.dart';
import 'package:urbantutorsapp/utils/api_config.dart';
import 'package:urbantutorsapp/utils/app_logger.dart';
import 'package:urbantutorsapp/utils/class_order.dart';

class LeadClass {
  final int classId;
  final String className;

  /// The board this class was loaded for (not part of the API response).
  final int? boardId;

  const LeadClass({
    required this.classId,
    required this.className,
    this.boardId,
  });

  factory LeadClass.fromJson(Map<String, dynamic> json, {int? boardId}) {
    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      return 0;
    }

    String parseStr(dynamic v) => (v ?? '').toString();

    final id = json.containsKey('class_id')
        ? parseInt(json['class_id'])
        : parseInt(json['classId']);

    final name =
        json['ClassName'] ?? json['class_name'] ?? json['className'] ?? '';

    return LeadClass(
      classId: id,
      className: parseStr(name),
      boardId: boardId,
    );
  }

  Map<String, dynamic> toJson() => {
        // keep the original API keys
        'class_id': classId,
        'ClassName': className,
      };

  LeadClass copyWith({
    int? classId,
    String? className,
  }) {
    return LeadClass(
      classId: classId ?? this.classId,
      className: className ?? this.className,
      boardId: boardId,
    );
  }
}

class LeadSubject {
  final int subjectId;
  final String subjectName;
  final int? classId;
  final int? boardId;
  LeadSubject({
    required this.subjectId,
    required this.subjectName,
    this.classId,
    this.boardId,
  });

  factory LeadSubject.fromJson(Map<String, dynamic> j, {int? boardId, int? classId}) {
    final rawId = j['subject_id'] ?? j['id'];
    final rawName = j['subjectname'] ?? j['subject_name'] ?? j['name'];
    final rawClassId = j['class_id'] ?? j['classId'];
    return LeadSubject(
      subjectId: int.tryParse('$rawId') ?? 0,
      subjectName: (rawName ?? '').toString(),
      classId: rawClassId != null ? int.tryParse('$rawClassId') : classId,
      boardId: boardId,
    );
  }
}

class LeadChapter {
  final int chapterId;
  final String chapterName;
  LeadChapter({required this.chapterId, required this.chapterName});

  factory LeadChapter.fromJson(Map<String, dynamic> j) {
    final rawId = j['chapter_id'] ?? j['id'];
    final rawName = j['ChapterName'] ?? j['chapter_name'] ?? j['name'];
    return LeadChapter(
        chapterId: int.tryParse('$rawId') ?? 0,
        chapterName: (rawName ?? '').toString());
  }
}

class ChapterDetailsResponse {
  final bool success;
  final ChapterDetailsData data;
  final String message;

  ChapterDetailsResponse({
    required this.success,
    required this.data,
    required this.message,
  });

  factory ChapterDetailsResponse.fromJson(Map<String, dynamic> json) {
    return ChapterDetailsResponse(
      success: json['success'] ?? false,
      data: ChapterDetailsData.fromJson(json['data'] ?? {}),
      message: json['message'] ?? '',
    );
  }
}

class ChapterDetailsData {
  final String boardName;
  final String className;
  final String subjectName;
  final String chapterName;
  final String imageurl;
  final List<ChapterDetail> chapterDetail;

  ChapterDetailsData({
    required this.boardName,
    required this.className,
    required this.subjectName,
    required this.chapterName,
    required this.imageurl,
    required this.chapterDetail,
  });

  factory ChapterDetailsData.fromJson(Map<String, dynamic> json) {
    return ChapterDetailsData(
      boardName: json['boardName'] ?? '',
      className: json['className'] ?? '',
      subjectName: json['subjectName'] ?? '',
      chapterName: json['chapterName'] ?? '',
      imageurl: json['imageurl'] ?? '',
      chapterDetail: (json['chapter_detail'] as List<dynamic>? ?? [])
          .map((e) => ChapterDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ChapterDetail {
  final int id;
  final int boardId;
  final int boardclassId;
  final int boardsubjectId;
  final int chapterId;
  final String type;
  final String hedingName;
  final String image;
  final String content;
  final int status;
  final String createdAt;
  final String updatedAt;

  ChapterDetail({
    required this.id,
    required this.boardId,
    required this.boardclassId,
    required this.boardsubjectId,
    required this.chapterId,
    required this.type,
    required this.hedingName,
    required this.image,
    required this.content,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ChapterDetail.fromJson(Map<String, dynamic> json) {
    return ChapterDetail(
      id: json['id'] ?? 0,
      boardId: json['board_id'] ?? 0,
      boardclassId: json['boardclass_id'] ?? 0,
      boardsubjectId: json['boardsubject_id'] ?? 0,
      chapterId: json['chapter_id'] ?? 0,
      type: json['type'] ?? '',
      hedingName: json['heding_name'] ?? '',
      image: json['image'] ?? '',
      content: json['content'] ?? '',
      status: json['status'] ?? 0,
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
    );
  }
}

class LeadMetaService {
  static String get _base => ApiConfig.baseUrl.replaceFirst(RegExp(r'/$'), '');
  Future<List<LeadClass>> getClassesByBoard(int boardId) async {
    final uri = Uri.parse('$_base/leadclassget');
    final res = await _postWithRetry(uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded'
      },
      body: {'board_id': boardId.toString()},
    );
    debugPrint("[API] POST ${res.body}");
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final body = _decodeJson(res.body);
      final list = body['data'] ?? [];
      return sortedByClass(
          List.from(list).map((e) => LeadClass.fromJson(
              Map<String, dynamic>.from(e),
              boardId: boardId)),
          (c) => c.className);
    }
    throw ApiException('Failed to load classes (${res.statusCode})');
  }

  /// Subjects of every given class, asked for one class at a time: the server
  /// answers parallel requests with HTTP 500. Throws if any class fails, so a
  /// partial list is never mistaken for the full one.
  Future<List<LeadSubject>> getSubjectsForClasses(
      Iterable<LeadClass> classes) async {
    final merged = <int, LeadSubject>{};
    for (final c in classes) {
      final list = await getSubjectsByClassAndBoard(
          classId: c.classId, boardId: c.boardId!);
      for (final s in list) {
        if (s.subjectId > 0 && s.subjectName.isNotEmpty) {
          merged[s.subjectId] = s;
        }
      }
    }
    return merged.values.toList();
  }

  Future<List<LeadSubject>> getSubjectsByClassAndBoard(
      {required int classId, required int boardId}) async {
    final uri = Uri.parse('$_base/leadgetsubjects');
    final res = await _postWithRetry(uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded'
      },
      body: {'board_id': boardId.toString(), 'class_id': classId.toString()},
    );
    debugPrint("[API] POST ${res.body}");
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final body = _decodeJson(res.body);
      final list = body['data'] ?? [];
      return sortedBySubject(
          List.from(list).map((e) => LeadSubject.fromJson(
              Map<String, dynamic>.from(e),
              boardId: boardId,
              classId: classId)),
          (s) => s.subjectName);
    }
    throw ApiException('Failed to load subjects (${res.statusCode})');
  }

  Future<List<LeadChapter>> getChaptersBySubject(
      {required int subjectId, required String type}) async {
    final uri = Uri.parse('$_base/leadgetchapters');
    final res = await _httpPost(uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded'
      },
      body: {
        'subject_id': subjectId.toString(),
        'type': type,
      },
    );
    debugPrint("[API] POST ${res.body}");
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final body = _decodeJson(res.body);
      final list = body['data'] ?? [];
      return List.from(list)
          .map((e) => LeadChapter.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw ApiException('Failed to load chapters (${res.statusCode})');
  }

  Future<ChapterDetails> getChapterDetails({
    required int chapterId,
    required String type,
  }) async {
    final uri = Uri.parse('$_base/getchapterdetails');
    final res = await _httpPost(uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded'
      },
      body: {
        'chapter_id': chapterId.toString(),
        'type': type,
      },
    );
    debugPrint("[API] POST ${res.body}");
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final body = _decodeJson(res.body);
      final data = body['data'] ?? {};
      return ChapterDetails.fromJson(Map<String, dynamic>.from(data));
    }
    throw ApiException('Failed to load chapter details (${res.statusCode})');
  }
}

/// [_httpPost] for read-only lookups, retried when the server answers 5xx.
Future<http.Response> _postWithRetry(Uri uri,
    {Map<String, String>? headers, Object? body}) async {
  for (var attempt = 1;; attempt++) {
    final res = await _httpPost(uri, headers: headers, body: body);
    if (res.statusCode < 500 || attempt == 3) return res;
    await Future.delayed(Duration(milliseconds: 300 * attempt));
  }
}

/// POST with a timeout; maps network failures to readable [ApiException]s.
Future<http.Response> _httpPost(Uri uri,
    {Map<String, String>? headers, Object? body}) async {
  try {
    return await http
        .post(uri, headers: headers, body: body)
        .timeout(const Duration(seconds: 20));
  } on TimeoutException catch (te) {
    AppLogger.apiError(
      'LeadMeta API request timeout (20s)',
      method: 'POST',
      url: uri.toString(),
      error: te,
    );
    throw const ApiException(
        'The server is taking too long to respond. Please try again.');
  } on SocketException catch (se) {
    AppLogger.apiError(
      'LeadMeta API socket error: No internet connection',
      method: 'POST',
      url: uri.toString(),
      error: se,
    );
    throw const ApiException(
        'No internet connection. Please check your network and try again.');
  }
}

/// Decodes a JSON body, or throws a readable [ApiException].
dynamic _decodeJson(String body) {
  try {
    return jsonDecode(body);
  } on FormatException catch (fe) {
    AppLogger.apiError(
      'LeadMeta API returned invalid JSON response',
      error: fe,
    );
    throw const ApiException(
        'Unexpected response from server. Please try again later.');
  }
}
