import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import '../utils/app_constants.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;
  ApiException(this.message, {this.statusCode, this.errors = const {}});

  /// First validation message for [field], if the server sent one (422).
  String? fieldError(String field) {
    final e = errors[field];
    if (e is List && e.isNotEmpty) return e.first.toString();
    if (e is String) return e;
    return null;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class UnauthorizedException extends ApiException {
  UnauthorizedException()
      : super('Session expired. Please log in again.', statusCode: 401);
}

class NoInternetException extends ApiException {
  NoInternetException() : super('No internet connection.', statusCode: 0);
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final _storage = const FlutterSecureStorage();
  static const _timeout = Duration(seconds: 30);

  /// Paths are relative to [AppConstants.baseUrl] (…/api/v1/vendor); a full
  /// URL (only Pusher's channel auth) is used as-is.
  Uri _url(String path) => Uri.parse(
      path.startsWith('http') ? path : '${AppConstants.baseUrl}$path');

  /// Stands in for the network in widget tests.
  @visibleForTesting
  http.Client? testClient;

  http.Client _createClient() {
    if (testClient != null) return testClient!;
    if (kDebugMode) {
      final httpClient = HttpClient()
        ..badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
      return IOClient(httpClient);
    }
    return http.Client();
  }

  Future<Map<String, String>> _buildHeaders({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final token = await _storage.read(key: AppConstants.tokenKey);
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<dynamic> get(String path, {bool auth = true}) async {
    final headers = await _buildHeaders(auth: auth);
    return _execute(() => _createClient()
        .get(_url(path), headers: headers)
        .timeout(_timeout));
  }

  Future<dynamic> post(String path, Map<String, dynamic> body,
      {bool auth = true}) async {
    final headers = await _buildHeaders(auth: auth);
    return _execute(() => _createClient()
        .post(_url(path),
            headers: headers, body: jsonEncode(body))
        .timeout(_timeout));
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final headers = await _buildHeaders();
    return _execute(() => _createClient()
        .put(_url(path),
            headers: headers, body: jsonEncode(body))
        .timeout(_timeout));
  }

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) async {
    final headers = await _buildHeaders();
    return _execute(() => _createClient()
        .patch(_url(path),
            headers: headers, body: body != null ? jsonEncode(body) : null)
        .timeout(_timeout));
  }

  Future<dynamic> delete(String path, [Map<String, dynamic>? body]) async {
    final headers = await _buildHeaders();
    return _execute(() => _createClient()
        .delete(_url(path),
            headers: headers, body: body != null ? jsonEncode(body) : null)
        .timeout(_timeout));
  }

  /// Form-encoded POST (used by the Pusher channel authorizer).
  Future<dynamic> postForm(String path, Map<String, String> fields,
      {Duration timeout = _timeout}) async {
    final headers = await _buildHeaders();
    headers.remove('Content-Type');
    return _execute(() => _createClient()
        .post(_url(path),
            headers: headers, body: fields)
        .timeout(timeout));
  }

  Future<dynamic> multipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    String? fileField,
    File? file,
  }) async {
    final headers = await _buildHeaders();
    headers.remove('Content-Type');
    return _execute(() async {
      final request = http.MultipartRequest(
          method, _url(path))
        ..headers.addAll(headers)
        ..fields.addAll(fields);
      if (file != null && fileField != null) {
        request.files
            .add(await http.MultipartFile.fromPath(fileField, file.path));
      }
      final streamed = await _createClient().send(request).timeout(_timeout);
      return http.Response.fromStream(streamed);
    });
  }

  /// Debug builds only: prints every response (pretty JSON when it is JSON).
  void _logResponse(http.Response res) {
    if (!kDebugMode) return;
    final req = res.request;
    String body = res.body;
    try {
      body = const JsonEncoder.withIndent('  ').convert(jsonDecode(res.body));
    } catch (_) {}
    debugPrint(
      '[API] ${req?.method} ${req?.url} → ${res.statusCode}\n$body',
      wrapWidth: 1000, // long bodies are split instead of cut off by logcat
    );
  }

  Future<dynamic> _execute(Future<http.Response> Function() fn) async {
    try {
      final res = await fn();
      _logResponse(res);
      final body = res.body.trim().isEmpty ? null : jsonDecode(res.body);
      final message = body is Map ? body['message'] as String? : null;
      switch (res.statusCode) {
        case >= 200 && < 300:
          return body ?? const <String, dynamic>{};
        case 401:
          throw UnauthorizedException();
        case 422:
          final errors = body is Map && body['errors'] is Map
              ? (body['errors'] as Map).cast<String, dynamic>()
              : const <String, dynamic>{};
          final first = errors.isNotEmpty ? errors.values.first : null;
          final msg = (first is List && first.isNotEmpty)
              ? first.first.toString()
              : message ?? 'Validation error';
          throw ApiException(msg, statusCode: 422, errors: errors);
        default:
          throw ApiException(message ?? 'Something went wrong',
              statusCode: res.statusCode);
      }
    } on SocketException catch (e) {
      debugPrint('[API] no connection: $e');
      throw NoInternetException();
    } on TimeoutException {
      debugPrint('[API] request timed out');
      throw ApiException('Request timed out. Please try again.', statusCode: 0);
    } on HandshakeException catch (e) {
      debugPrint('[API] SSL error: $e');
      throw ApiException('SSL error.', statusCode: 0);
    } on FormatException catch (e) {
      debugPrint('[API] response is not JSON: $e');
      throw ApiException('Invalid server response.', statusCode: 0);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(e.toString(), statusCode: 0);
    }
  }
}
