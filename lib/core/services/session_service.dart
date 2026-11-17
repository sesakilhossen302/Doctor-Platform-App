import 'package:get/get.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import 'push_service.dart';
import 'realtime_service.dart';
import 'storage_service.dart';

/// App-wide state: who is logged in (patient or doctor) and which area they browse.
class SessionService extends GetxService {
  StorageService get _storage => Get.find();

  final userName = RxnString();
  final userPhone = RxnString();
  final role = RxnString();
  final location = Rxn<SelectedLocation>();

  bool get isLoggedIn => _storage.accessToken != null;
  bool get isDoctor => role.value == 'DOCTOR';

  Future<SessionService> init() async {
    final user = await _storage.readUser();
    userName.value = user?['name'] as String?;
    userPhone.value = user?['phone'] as String?;
    role.value = user?['role'] as String?;
    final loc = await _storage.readLocation();
    if (loc != null) location.value = SelectedLocation.fromJson(loc);
    if (isLoggedIn) Get.find<RealtimeService>().connect();
    return this;
  }

  Future<void> onLoggedIn(Map<String, dynamic> res) async {
    await _storage.saveTokens(res['accessToken'] as String, res['refreshToken'] as String);
    final user = res['user'] as Map<String, dynamic>;
    await _storage.saveUser(user);
    userName.value = user['name'] as String?;
    userPhone.value = user['phone'] as String?;
    role.value = user['role'] as String?;
    Get.find<RealtimeService>().connect();
    if (Get.isRegistered<PushService>()) Get.find<PushService>().registerIfLoggedIn();
  }

  Future<void> setName(String? name) async {
    userName.value = name;
    await _storage.saveUser({'name': name, 'phone': userPhone.value, 'role': role.value});
  }

  Future<void> setLocation(SelectedLocation loc) async {
    location.value = loc;
    await _storage.saveLocation(loc.toJson());
  }

  /// Browse doctors from all over Bangladesh.
  Future<void> clearLocation() async {
    location.value = null;
    await _storage.clearLocation();
  }

  Future<void> logout() async {
    // Stop pushes to this phone first, while the access token is still valid.
    if (Get.isRegistered<PushService>()) await Get.find<PushService>().unregister();
    final refresh = _storage.refreshToken;
    if (refresh != null) {
      try {
        await AuthRepository().logout(refresh);
      } catch (_) {/* best effort */}
    }
    Get.find<RealtimeService>().disconnect();
    await _storage.clearSession();
    userName.value = null;
    userPhone.value = null;
    role.value = null;
  }
}
