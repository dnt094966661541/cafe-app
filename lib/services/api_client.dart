import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

/// Lỗi khi gọi API. [message] là câu tiếng Việt có thể hiện thẳng cho người dùng.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.network = false});

  final String message;
  final int? statusCode;

  /// true nếu không kết nối được tới máy chủ (mất mạng, server chưa chạy...).
  final bool network;

  @override
  String toString() => message;
}

/// Lớp duy nhất nói chuyện với máy chủ: gắn token đăng nhập, đổi JSON, báo lỗi.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  /// Token JWT của người đang đăng nhập (null nếu chưa đăng nhập).
  String? token;

  /// Được gọi khi máy chủ báo token hết hạn hoặc không hợp lệ.
  VoidCallback? onUnauthorized;

  /// false khi lần gọi gần nhất không tới được máy chủ.
  final ValueNotifier<bool> online = ValueNotifier<bool>(true);

  static const Duration _timeout = Duration(seconds: 12);

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body);

  Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final uri = Uri.parse('$kApiBaseUrl$path');
    final sentToken = token;
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      if (sentToken != null) 'Authorization': 'Bearer $sentToken',
    };
    final payload = body == null ? null : jsonEncode(body);

    http.Response res;
    try {
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: payload)
              .timeout(_timeout);
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: payload)
              .timeout(_timeout);
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: headers).timeout(_timeout);
          break;
        default:
          res = await http.get(uri, headers: headers).timeout(_timeout);
      }
    } on Exception {
      // TimeoutException, SocketException, ClientException...
      online.value = false;
      throw ApiException(
        'Không kết nối được máy chủ. Hãy kiểm tra mạng và địa chỉ máy chủ.',
        network: true,
      );
    }

    online.value = true;

    dynamic data;
    final text = utf8.decode(res.bodyBytes);
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    var message = 'Có lỗi xảy ra (mã ${res.statusCode})';
    if (data is Map && data['message'] is String) {
      message = data['message'] as String;
    } else if (res.statusCode == 401) {
      message = 'Phiên đăng nhập đã hết hạn';
    }

    // Chỉ coi là hết phiên nếu chính token vừa gửi bị từ chối
    // (không áp dụng cho đăng nhập sai mật khẩu vì lúc đó chưa có token).
    if (res.statusCode == 401 && sentToken != null && sentToken == token) {
      onUnauthorized?.call();
    }
    throw ApiException(message, statusCode: res.statusCode);
  }
}
