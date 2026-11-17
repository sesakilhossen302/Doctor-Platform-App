import 'dart:async';

import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

import '../constants/app_config.dart';
import '../routes/app_routes.dart';
import '../services/storage_service.dart';

/// Thrown for any failed API call, with a message safe to show to the user.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Single HTTP client for the whole app.
/// - Adds the Bearer token to every request.
/// - On 401, refreshes the token once (shared by all concurrent requests) and retries.
/// - Converts errors into friendly Bangla messages.
class ApiClient extends GetxService {
  late final Dio _dio;
  StorageService get _storage => Get.find<StorageService>();
  Completer<bool>? _refreshing;

  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: {'Accept': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = _storage.accessToken;
        if (token != null && options.extra['auth'] != false) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final isAuthCall = error.requestOptions.path.startsWith('/auth/');
        if (error.response?.statusCode == 401 && !isAuthCall && _storage.refreshToken != null) {
          if (await _refresh()) {
            final retry = error.requestOptions..headers['Authorization'] = 'Bearer ${_storage.accessToken}';
            try {
              return handler.resolve(await _dio.fetch(retry));
            } catch (_) {/* fall through */}
          }
          await _storage.clearSession();
          Get.offAllNamed(AppRoutes.login);
        }
        handler.next(error);
      },
    ));
  }

  Future<bool> _refresh() async {
    if (_refreshing != null) return _refreshing!.future;
    final completer = _refreshing = Completer<bool>();
    try {
      final res = await _dio.post('/auth/refresh', data: {'refreshToken': _storage.refreshToken}, options: Options(extra: {'auth': false}));
      await _storage.saveTokens(res.data['accessToken'], res.data['refreshToken']);
      completer.complete(true);
    } catch (_) {
      completer.complete(false);
    } finally {
      _refreshing = null;
    }
    return completer.future;
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _wrap(() => _dio.get(path, queryParameters: query?..removeWhere((_, v) => v == null || v == '')));

  Future<T> post<T>(String path, {Object? data}) => _wrap(() => _dio.post(path, data: data));

  Future<T> patch<T>(String path, {Object? data}) => _wrap(() => _dio.patch(path, data: data));

  Future<T> _wrap<T>(Future<Response> Function() call) async {
    try {
      final res = await call();
      return res.data as T;
    } on DioException catch (e) {
      throw ApiException(_message(e), statusCode: e.response?.statusCode);
    }
  }

  String _message(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'সার্ভারে পৌঁছাতে দেরি হচ্ছে। আবার চেষ্টা করুন।';
      case DioExceptionType.connectionError:
        return 'ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না।';
      default:
        break;
    }
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.join(', ') : m.toString();
    }
    return 'কিছু একটা সমস্যা হয়েছে। আবার চেষ্টা করুন।';
  }
}
