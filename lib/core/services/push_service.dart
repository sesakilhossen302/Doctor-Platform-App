import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../network/api_client.dart';
import '../routes/app_routes.dart';
import 'session_service.dart';

/// Firebase push notifications.
///
/// No google-services.json is bundled: the Firebase app settings are entered by an admin
/// (Admin → Settings → Integrations) and fetched from `/app-config` at startup, so push can be
/// switched on or changed without rebuilding the app.
class PushService extends GetxService {
  final ready = false.obs;
  String? _token;
  StreamSubscription? _refreshSub;

  String get _platform => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  /// Call once at startup; never throws (push is optional).
  Future<void> init() async {
    if (kIsWeb) return;
    try {
      final cfg = await Get.find<ApiClient>().get<Map<String, dynamic>>('/app-config', query: {'platform': _platform});
      final fb = cfg['firebase'] as Map<String, dynamic>?;
      if (fb == null) {
        debugPrint('Push: Firebase not configured in admin settings — skipped');
        return;
      }
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: fb['apiKey'] as String,
            appId: fb['appId'] as String,
            messagingSenderId: fb['messagingSenderId'] as String,
            projectId: fb['projectId'] as String,
          ),
        );
      }
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      // firebase_messaging 17+: register() then receive the token (and later refreshes) via onRegistered.
      _refreshSub = messaging.onRegistered.listen((t) {
        _token = t;
        registerIfLoggedIn();
      });
      await messaging.register();
      // User tapped a notification while the app was in the background…
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      // …or the notification launched the app from closed.
      final initial = await messaging.getInitialMessage();
      if (initial != null) Future.delayed(const Duration(milliseconds: 1500), () => _open(initial));
      ready.value = true;
      await registerIfLoggedIn();
    } catch (e) {
      debugPrint('Push init failed: $e');
    }
  }

  /// Tell the server which device belongs to the logged-in user.
  Future<void> registerIfLoggedIn() async {
    if (_token == null || !Get.find<SessionService>().isLoggedIn) return;
    try {
      await Get.find<ApiClient>().post('/devices', data: {'token': _token, 'platform': _platform});
    } catch (e) {
      debugPrint('Push register failed: $e');
    }
  }

  /// Stop pushes to this phone after logout (call while the session token is still valid).
  Future<void> unregister() async {
    if (_token == null) return;
    try {
      await Get.find<ApiClient>().post('/devices/remove', data: {'token': _token, 'platform': _platform});
    } catch (_) {}
  }

  void _open(RemoteMessage msg) {
    final session = Get.find<SessionService>();
    if (!session.isLoggedIn) return;
    switch (msg.data['type']) {
      case 'call':
        // Doctor home checks for a ringing call on load and shows the incoming-call screen.
        if (session.isDoctor) Get.offAllNamed(AppRoutes.doctorHome);
      case 'callrequest':
        Get.toNamed(AppRoutes.instantCall);
      default:
        if (!session.isDoctor) Get.offAllNamed(AppRoutes.shell);
    }
  }

  @override
  void onClose() {
    _refreshSub?.cancel();
    super.onClose();
  }
}
