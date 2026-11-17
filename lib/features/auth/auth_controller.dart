import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/session_service.dart';
import '../../data/repositories/repositories.dart';

enum LoginMethod { phone, email }

class AuthController extends GetxController {
  final _repo = AuthRepository();
  final phoneCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final otpCtrl = TextEditingController();

  final method = LoginMethod.phone.obs;
  final emailAvailable = false.obs;
  final consent = false.obs;
  final loading = false.obs;
  final error = RxnString();
  final resendIn = 0.obs;
  final devCode = RxnString();
  final sentByEmail = false.obs;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    // If the admin has connected Gmail, offer (and default to) email login.
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    try {
      final c = await _repo.appConfig();
      emailAvailable.value = c['emailLogin'] == true;
      if (emailAvailable.value) method.value = LoginMethod.email;
    } catch (_) {/* offline — phone login still shown */}
  }

  /// Accepts 01XXXXXXXXX (11 digits). The +880 prefix is shown as fixed UI.
  bool get phoneValid => RegExp(r'^01[3-9]\d{8}$').hasMatch(phoneCtrl.text.trim());
  bool get emailValid => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(emailCtrl.text.trim());

  Map<String, String> get _identifier =>
      method.value == LoginMethod.email ? {'email': emailCtrl.text.trim().toLowerCase()} : {'phone': phoneCtrl.text.trim()};

  /// Shown on the OTP screen ("code sent to …").
  String get destination => method.value == LoginMethod.email ? emailCtrl.text.trim() : '+88 ${phoneCtrl.text.trim()}';

  void switchMethod(LoginMethod m) {
    method.value = m;
    error.value = null;
  }

  Future<void> requestOtp({bool resend = false}) async {
    if (method.value == LoginMethod.phone && !phoneValid) {
      error.value = 'সঠিক মোবাইল নম্বর দিন (যেমন 01712345678)';
      return;
    }
    if (method.value == LoginMethod.email && !emailValid) {
      error.value = 'সঠিক ইমেইল ঠিকানা দিন';
      return;
    }
    if (!consent.value) {
      error.value = 'চালিয়ে যেতে শর্তাবলী ও গোপনীয়তা নীতিতে সম্মতি দিন';
      return;
    }
    error.value = null;
    loading.value = true;
    try {
      final res = await _repo.requestOtp(_identifier);
      devCode.value = res['devCode'] as String?;
      sentByEmail.value = res['channel'] == 'email';
      _startTimer();
      if (!resend) Get.toNamed(AppRoutes.otp);
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      loading.value = false;
    }
  }

  Future<void> verify() async {
    final code = otpCtrl.text.trim();
    if (code.length != 6) return;
    error.value = null;
    loading.value = true;
    try {
      final res = await _repo.verifyOtp(_identifier, code);
      final session = Get.find<SessionService>();
      await session.onLoggedIn(res);
      // Same app, two experiences: doctors get the doctor app, everyone else the patient app.
      Get.offAllNamed(session.isDoctor ? AppRoutes.doctorHome : AppRoutes.shell);
    } on ApiException catch (e) {
      error.value = e.message;
      otpCtrl.clear();
    } finally {
      loading.value = false;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    resendIn.value = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (resendIn.value <= 1) t.cancel();
      resendIn.value--;
    });
  }

  @override
  void onClose() {
    _timer?.cancel();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    otpCtrl.dispose();
    super.onClose();
  }
}
