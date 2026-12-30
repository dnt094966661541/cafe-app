import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// Thông báo đẩy qua Firebase Cloud Messaging.
///
/// Firebase Installation ID được gửi lên server và dùng làm đích gửi push.
/// Nếu chưa cấu hình Firebase thì ứng dụng vẫn chạy, chỉ bỏ qua thông báo đẩy.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  final ApiClient _api = ApiClient.instance;
  bool _ready = false;
  String? _fid;

  /// Gọi khi có thông báo đến lúc đang mở ứng dụng (để làm mới dữ liệu ngay).
  VoidCallback? onMessage;

  bool get ready => _ready;

  Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _ready = true;

      FirebaseMessaging.onMessage.listen((_) => onMessage?.call());
      FirebaseMessaging.instance.onRegistered.listen((fid) {
        _fid = fid;
        _syncRegistration(fid);
      });
    } catch (e) {
      _ready = false;
      debugPrint('Firebase chưa được cấu hình, bỏ qua thông báo đẩy: $e');
    }
  }

  /// Đăng ký mã cài đặt Firebase với máy chủ sau khi đăng nhập.
  Future<void> register() async {
    if (!_ready || _api.token == null) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      await FirebaseMessaging.instance.register();
      final fid = _fid;
      if (fid != null) await _syncRegistration(fid);
    } catch (e) {
      debugPrint('Không đăng ký được thiết bị Firebase: $e');
    }
  }

  Future<void> _syncRegistration(String fid) async {
    if (!_ready || _api.token == null) return;
    try {
      await _api.post('/api/devices', {'token': fid});
    } on ApiException catch (e) {
      debugPrint('Không đăng ký được thiết bị: ${e.message}');
    } catch (e) {
      debugPrint('Lỗi đăng ký thiết bị Firebase: $e');
    }
  }

  /// Báo máy chủ ngừng gửi thông báo tới thiết bị này. Gọi trước khi đăng xuất.
  Future<void> unregister() async {
    final fid = _fid;
    if (!_ready || fid == null || _api.token == null) return;
    try {
      await _api.post('/api/devices/unregister', {'token': fid});
    } catch (_) {
      // Không quan trọng: máy chủ sẽ tự dọn mã không còn dùng được.
    }
  }
}