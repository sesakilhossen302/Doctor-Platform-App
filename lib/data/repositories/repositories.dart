import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../models/models.dart';

/// Repositories are the only layer that knows API paths. Controllers depend on these.

class AuthRepository {
  ApiClient get _api => Get.find();

  /// `id` is {'phone': …} or {'email': …}. Returns {channel, devCode?}.
  /// devCode is only present in demo mode (no Gmail/SMS configured on the server).
  Future<Map<String, dynamic>> requestOtp(Map<String, String> id) => _api.post<Map<String, dynamic>>('/auth/otp/request', data: id);

  Future<Map<String, dynamic>> verifyOtp(Map<String, String> id, String code) =>
      _api.post<Map<String, dynamic>>('/auth/otp/verify', data: {...id, 'code': code});

  /// Public settings the login screen needs (e.g. whether email codes are available).
  Future<Map<String, dynamic>> appConfig() => _api.get<Map<String, dynamic>>('/app-config');

  Future<void> logout(String refreshToken) => _api.post('/auth/logout', data: {'refreshToken': refreshToken});
}

class ProfileRepository {
  ApiClient get _api => Get.find();

  Future<UserProfile> me() async => UserProfile.fromJson(await _api.get<Map<String, dynamic>>('/users/me'));

  Future<UserProfile> update(Map<String, dynamic> data) async => UserProfile.fromJson(await _api.patch<Map<String, dynamic>>('/users/me', data: data));
}

class CatalogRepository {
  ApiClient get _api => Get.find();
  List<DivisionTree>? _tree;
  List<Specialty>? _specialties;

  /// Cached in memory for the session — master data rarely changes.
  Future<List<DivisionTree>> locationTree() async {
    return _tree ??= (await _api.get<List<dynamic>>('/locations/tree')).map((e) => DivisionTree.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Specialty>> specialties({bool refresh = false}) async {
    if (refresh) _specialties = null;
    return _specialties ??= (await _api.get<List<dynamic>>('/specialties')).map((e) => Specialty.fromJson(e as Map<String, dynamic>)).toList();
  }
}

class DoctorFilter {
  DoctorFilter({this.divisionId, this.districtId, this.specialtyId, this.type, this.sort = 'rating', this.q, this.availableNow});
  final int? divisionId;
  final int? districtId;
  final int? specialtyId;
  final ConsultationType? type;
  final String sort;
  final String? q;
  final bool? availableNow;

  DoctorFilter copyWith({int? specialtyId, ConsultationType? type, bool clearType = false, String? sort, String? q}) => DoctorFilter(
        divisionId: divisionId,
        districtId: districtId,
        specialtyId: specialtyId ?? this.specialtyId,
        type: clearType ? null : (type ?? this.type),
        sort: sort ?? this.sort,
        q: q ?? this.q,
        availableNow: availableNow,
      );

  Map<String, dynamic> toQuery() => {
        'divisionId': divisionId,
        'districtId': districtId,
        'specialtyId': specialtyId,
        'type': type?.api,
        'sort': sort,
        'q': q,
        if (availableNow == true) 'availableNow': 'true',
      };
}

class DoctorRepository {
  ApiClient get _api => Get.find();

  Future<Paged<DoctorCard>> list(DoctorFilter f, {int page = 1, int limit = 20}) async {
    final res = await _api.get<Map<String, dynamic>>('/doctors', query: {...f.toQuery(), 'page': page, 'limit': limit});
    return Paged.fromJson(res, DoctorCard.fromJson);
  }

  Future<DoctorDetail> detail(String id) async => DoctorDetail.fromJson(await _api.get<Map<String, dynamic>>('/doctors/$id'));

  Future<List<AvailableDate>> availableDates(String id, ConsultationType type) async =>
      (await _api.get<List<dynamic>>('/doctors/$id/available-dates', query: {'type': type.api}))
          .map((e) => AvailableDate.fromJson(e as Map<String, dynamic>))
          .toList();

  Future<({bool onLeave, List<Slot> slots})> slots(String id, String date, ConsultationType type) async {
    final res = await _api.get<Map<String, dynamic>>('/doctors/$id/slots', query: {'date': date, 'type': type.api});
    return (
      onLeave: res['onLeave'] as bool,
      slots: (res['slots'] as List).map((e) => Slot.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class AppointmentRepository {
  ApiClient get _api => Get.find();

  Future<FeeBreakdown> quote(String doctorId, ConsultationType type) async =>
      FeeBreakdown.fromJson(await _api.post<Map<String, dynamic>>('/appointments/quote', data: {'doctorId': doctorId, 'type': type.api}));

  Future<Appointment> create({
    required String doctorId,
    required ConsultationType type,
    required DateTime startAt,
    required String patientName,
    int? patientAge,
    String? patientGender,
    String? reason,
  }) async {
    final res = await _api.post<Map<String, dynamic>>('/appointments', data: {
      'doctorId': doctorId,
      'type': type.api,
      'startAt': startAt.toUtc().toIso8601String(),
      'patientName': patientName,
      'patientAge': ?patientAge,
      'patientGender': ?patientGender,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
    return Appointment.fromJson(res);
  }

  Future<Paged<Appointment>> mine(String tab, {int page = 1}) async =>
      Paged.fromJson(await _api.get<Map<String, dynamic>>('/appointments/me', query: {'tab': tab, 'page': page, 'limit': 20}), Appointment.fromJson);

  Future<Appointment> cancel(String id) async =>
      Appointment.fromJson(await _api.post<Map<String, dynamic>>('/appointments/me/$id/cancel', data: {'reason': 'Cancelled by patient'}));
}
