import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:urbantutorsapp/services/api_exception.dart';
import 'package:urbantutorsapp/utils/api_constants.dart';
import 'package:urbantutorsapp/utils/dio_logger_interceptor.dart';
import 'package:urbantutorsapp/utils/app_logger.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

export 'package:urbantutorsapp/services/api_exception.dart';

class ApiService {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      // Profile forms upload photos; allow slow mobile connections.
      sendTimeout: const Duration(seconds: 60),
      headers: {'Accept': 'application/json'},
      // Let 4xx still return to us for message parsing
      validateStatus: (code) => code != null && code < 500,
    ),
  )..interceptors.add(DioLoggerInterceptor());

  /// The underlying client; exposed so tests can install a fake adapter.
  @visibleForTesting
  static Dio get dio => _dio;

  /// `data` should be:
  /// - `FormData()` (recommended for your APIs) OR
  /// - plain `Map<String, dynamic>` (we'll wrap to FormData)
  static Future<Response> post(
    String path,
    dynamic data, {
    String? token,
    bool isJson = false, // keep for future JSON endpoints
  }) {
    final payload = (data is FormData)
        ? data
        : (isJson ? data : _toFormData(data));
    return _send('POST', path, data: payload, token: token, isJson: isJson);
  }

  /// Same as [post], but with `isJson: true` a Map is sent as JSON even when
  /// it is not already encoded.
  static Future<Response> postt(
    String path,
    dynamic data, {
    String? token,
    bool isJson = false,
  }) {
    final payload = isJson
        ? data
        : (data is FormData ? data : _toFormData(data));
    return _send('POST', path, data: payload, token: token, isJson: isJson);
  }

  static Future<Response> get(String path, {String? token}) =>
      _send('GET', path, token: token);

  static Future<Response> put(String path, dynamic data, {String? token}) =>
      _send('PUT', path, data: data, token: token, isJson: true);

  static Future<Response> delete(String path, {String? token}) =>
      _send('DELETE', path, token: token);

  static FormData _toFormData(dynamic data) =>
      FormData.fromMap(((data as Map?)?.cast<String, dynamic>()) ?? const {});

  static Future<Response> _send(
    String method,
    String path, {
    dynamic data,
    String? token,
    bool isJson = false,
  }) async {
    // Resolve Bearer token (explicit arg wins)
    final authToken = token ?? await StorageService.getToken();
    final hasToken = authToken != null && authToken.trim().isNotEmpty;
    final validToken = hasToken ? authToken.trim() : null;

    final headers = <String, String>{
      if (hasToken) ...{
        'Authorization': 'Bearer $validToken',
        'token': validToken!,
      },
      if (isJson) 'Content-Type': 'application/json',
    };

    // Ensure token is also forwarded in request data if supported (handles servers dropping Authorization header)
    dynamic requestData = data;
    if (hasToken) {
      if (requestData is FormData) {
        final hasField = requestData.fields.any((entry) => entry.key == 'token');
        if (!hasField) {
          requestData.fields.add(MapEntry('token', validToken!));
        }
      } else if (requestData is Map) {
        try {
          if (!requestData.containsKey('token')) {
            requestData['token'] = validToken!;
          }
        } catch (_) {
          requestData = Map<String, dynamic>.from(requestData);
          requestData['token'] = validToken!;
        }
      }
    }

    // Resolve relative paths so leading slashes don't wipe out the '/api/' prefix of baseUrl
    final resolvedPath = (path.startsWith('http://') || path.startsWith('https://'))
        ? path
        : (path.startsWith('/') ? path.substring(1) : path);

    final Response res;
    try {
      res = await _dio.request(
        resolvedPath,
        data: requestData,
        options: Options(method: method, headers: headers),
      );
    } on DioException catch (e) {
      AppLogger.apiError(
        '${e.type}: ${e.message}',
        method: method,
        url: resolvedPath,
        statusCode: e.response?.statusCode,
        error: e.response?.data,
      );
      throw ApiException(_messageFor(e), statusCode: e.response?.statusCode);
    }

    final status = res.statusCode ?? 0;
    final body = res.data;

    // A logged-in request rejected as unauthorized means the session is gone.
    if (status == 401 && hasToken) {
      final msg = _serverMessage(body) ??
          'Your session has expired. Please log in again.';
      AppLogger.apiError(
        msg,
        method: method,
        url: resolvedPath,
        statusCode: 401,
        error: body,
      );
      await Session.expire(token: validToken!);
      throw ApiException(
        msg,
        statusCode: status,
      );
    }

    // The token is still accepted but its account has been deleted.
    if (hasToken &&
        resolvedPath.endsWith('user_profile') &&
        _isAccountGone(body)) {
      const msg = 'Your account is no longer active. '
          'Please contact support if you think this is a mistake.';
      await Session.expire(token: validToken!, message: msg);
      throw ApiException(msg, statusCode: status);
    }

    // Anything that is not JSON (e.g. an HTML 404 page) can't be parsed by
    // the models, so fail here with a readable message instead of a cast error.
    if (body is! Map && body is! List) {
      final msg = status >= 400
          ? 'Server error ($status). Please try again later.'
          : 'Unexpected response from server. Please try again later.';
      AppLogger.apiError(
        msg,
        method: method,
        url: resolvedPath,
        statusCode: status,
        error: body,
      );
      throw ApiException(
        msg,
        statusCode: status,
      );
    }

    return res;
  }

  /// Whether a failed profile request says the user itself is gone. Must not
  /// match "... Profile Not Found", which is sent for new users.
  static bool _isAccountGone(dynamic body) {
    if (body is! Map || body['success'] == true) return false;
    return RegExp(
      r"\b(user|account)\s+(data\s+)?((is|was|has been)\s+)?(not found|deleted|does(n't| not) exist)",
      caseSensitive: false,
    ).hasMatch('${body['message'] ?? ''}');
  }

  static String? _serverMessage(dynamic body) {
    if (body is Map && body['message'] != null) {
      final msg = body['message'].toString().trim();
      if (msg.isNotEmpty) return msg;
    }
    return null;
  }

  static String _messageFor(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server is taking too long to respond. Please try again.';
      case DioExceptionType.connectionError:
        return 'No internet connection. Please check your network and try again.';
      case DioExceptionType.cancel:
        return 'Request was cancelled.';
      case DioExceptionType.badCertificate:
        return 'Secure connection failed. Please try again later.';
      case DioExceptionType.badResponse:
        return _serverMessage(e.response?.data) ??
            'Server error (${e.response?.statusCode}). Please try again later.';
      case DioExceptionType.unknown:
        return 'Something went wrong. Please check your connection and try again.';
    }
  }
}
