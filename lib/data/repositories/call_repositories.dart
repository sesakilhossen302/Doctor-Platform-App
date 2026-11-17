import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../models/call_models.dart';
import '../models/models.dart';

class PaymentRepository {
  ApiClient get _api => Get.find();

  /// Starts (or re-uses) a payment and completes it with the server's DEMO provider.
  /// With bKash the second step becomes the gateway redirect + server verification.
  Future<PaymentResult> payAppointment(String appointmentId) => _pay('/payments/appointments/$appointmentId');

  Future<PaymentResult> payCallRequest(String callRequestId) => _pay('/payments/call-requests/$callRequestId');

  Future<PaymentResult> _pay(String initiatePath) async {
    final init = await _api.post<Map<String, dynamic>>(initiatePath);
    final payment = init['payment'] as Map<String, dynamic>;
    final next = init['next'] as Map<String, dynamic>;
    if (next['type'] != 'demo-confirm') {
      throw ApiException('এই পেমেন্ট পদ্ধতি এখনো অ্যাপে যুক্ত হয়নি');
    }
    return PaymentResult.fromJson(await _api.post<Map<String, dynamic>>('/payments/${payment['id']}/demo-confirm'));
  }
}

class CallRepository {
  ApiClient get _api => Get.find();

  Future<RtcCredentials> credentials(String channel) async =>
      RtcCredentials.fromJson(await _api.get<Map<String, dynamic>>('/calls/token', query: {'channel': channel}));

  Future<Consultation> startForAppointment(String appointmentId) async =>
      Consultation.fromJson(await _api.post<Map<String, dynamic>>('/consultations', data: {'appointmentId': appointmentId}));

  Future<Consultation> get(String id) async => Consultation.fromJson(await _api.get<Map<String, dynamic>>('/consultations/$id'));

  Future<Consultation> accept(String id) async => Consultation.fromJson(await _api.post<Map<String, dynamic>>('/consultations/$id/accept'));

  Future<Consultation> reject(String id) async => Consultation.fromJson(await _api.post<Map<String, dynamic>>('/consultations/$id/reject'));

  Future<void> end(String id) => _api.post('/consultations/$id/end');
}

class CallCenterRepository {
  ApiClient get _api => Get.find();

  Future<FeeBreakdown> quote() async => FeeBreakdown.fromJson(await _api.get<Map<String, dynamic>>('/call-requests/quote'));

  Future<CallRequestModel> create({required CallMediaType media, String? reason}) async => CallRequestModel.fromJson(await _api.post<Map<String, dynamic>>(
        '/call-requests',
        data: {'media': media == CallMediaType.video ? 'VIDEO' : 'AUDIO', if (reason != null && reason.isNotEmpty) 'reason': reason},
      ));

  Future<CallRequestModel> get(String id) async => CallRequestModel.fromJson(await _api.get<Map<String, dynamic>>('/call-requests/me/$id'));

  Future<void> cancel(String id) => _api.post('/call-requests/me/$id/cancel');

  Future<void> hangUp(String id) => _api.post('/call-requests/me/$id/hang-up');
}

class DoctorPortalRepository {
  ApiClient get _api => Get.find();

  Future<DoctorMe> me() async => DoctorMe.fromJson(await _api.get<Map<String, dynamic>>('/doctor/me'));

  Future<void> setAvailability(bool value) => _api.patch('/doctor/availability', data: {'isAvailableNow': value});

  Future<List<Appointment>> appointments(String tab) async {
    final res = await _api.get<Map<String, dynamic>>('/doctor/appointments', query: {'tab': tab, 'limit': 30});
    return (res['items'] as List).map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Consultation>> consultations() async {
    final res = await _api.get<Map<String, dynamic>>('/doctor/consultations', query: {'limit': 20});
    return (res['items'] as List).map((e) => Consultation.fromJson(e as Map<String, dynamic>)).toList();
  }
}
