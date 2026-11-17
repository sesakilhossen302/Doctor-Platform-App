import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

/// Tokens live in the OS keychain/keystore (encrypted), never in plain prefs.
class StorageService extends GetxService {
  static const _access = 'access_token';
  static const _refresh = 'refresh_token';
  static const _user = 'user';
  static const _location = 'location';

  final _storage = const FlutterSecureStorage();

  String? accessToken;
  String? refreshToken;

  Future<StorageService> init() async {
    accessToken = await _storage.read(key: _access);
    refreshToken = await _storage.read(key: _refresh);
    return this;
  }

  Future<void> saveTokens(String access, String refresh) async {
    accessToken = access;
    refreshToken = refresh;
    await Future.wait([
      _storage.write(key: _access, value: access),
      _storage.write(key: _refresh, value: refresh),
    ]);
  }

  Future<void> saveUser(Map<String, dynamic> user) => _storage.write(key: _user, value: jsonEncode(user));

  Future<Map<String, dynamic>?> readUser() async {
    final raw = await _storage.read(key: _user);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> saveLocation(Map<String, dynamic> location) => _storage.write(key: _location, value: jsonEncode(location));

  Future<Map<String, dynamic>?> readLocation() async {
    final raw = await _storage.read(key: _location);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> clearLocation() => _storage.delete(key: _location);

  Future<void> clearSession() async {
    accessToken = null;
    refreshToken = null;
    await Future.wait([
      _storage.delete(key: _access),
      _storage.delete(key: _refresh),
      _storage.delete(key: _user),
    ]);
  }
}
