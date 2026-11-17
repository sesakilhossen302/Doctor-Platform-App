// Models for payments, calls (Agora), the call center and the doctor app.

enum CallMediaType { audio, video }

CallMediaType parseMedia(String? v) => v == 'VIDEO' ? CallMediaType.video : CallMediaType.audio;

class RtcCredentials {
  RtcCredentials({required this.appId, required this.channel, this.token, required this.uid});
  final String appId;
  final String channel;
  final String? token;
  final int uid;

  factory RtcCredentials.fromJson(Map<String, dynamic> j) => RtcCredentials(
        appId: j['appId'] as String,
        channel: j['channel'] as String,
        token: j['token'] as String?,
        uid: j['uid'] as int,
      );
}

/// RINGING · ONGOING · ENDED · REJECTED · MISSED · CANCELLED
class Consultation {
  Consultation({
    required this.id,
    required this.media,
    required this.channelName,
    required this.status,
    this.durationSec,
    this.appointmentId,
    this.callRequestId,
    required this.patientName,
    this.patientPhone,
    required this.doctorName,
    this.doctorNameBn,
    this.doctorPhoto,
    this.doctorSpecialtyBn,
    this.reason,
    this.agentNotes,
  });

  final String id;
  final CallMediaType media;
  final String channelName;
  final String status;
  final int? durationSec;
  final String? appointmentId;
  final String? callRequestId;
  final String patientName;
  final String? patientPhone;
  final String doctorName;
  final String? doctorNameBn;
  final String? doctorPhoto;
  final String? doctorSpecialtyBn;
  final String? reason;
  final String? agentNotes;

  String get doctorDisplayName => doctorNameBn?.isNotEmpty == true ? doctorNameBn! : doctorName;
  bool get isLive => status == 'RINGING' || status == 'ONGOING';

  factory Consultation.fromJson(Map<String, dynamic> j) {
    final d = j['doctor'] as Map<String, dynamic>;
    final p = j['patient'] as Map<String, dynamic>?;
    final a = j['appointment'] as Map<String, dynamic>?;
    final cr = j['callRequest'] as Map<String, dynamic>?;
    final specs = (d['specialties'] as List? ?? []).cast<Map<String, dynamic>>();
    return Consultation(
      id: j['id'] as String,
      media: parseMedia(j['media'] as String?),
      channelName: j['channelName'] as String,
      status: j['status'] as String,
      durationSec: j['durationSec'] as int?,
      appointmentId: j['appointmentId'] as String?,
      callRequestId: j['callRequestId'] as String?,
      patientName: (a?['patientName'] as String?) ?? (p?['name'] as String?) ?? 'রোগী',
      patientPhone: p?['phone'] as String?,
      doctorName: d['nameEn'] as String,
      doctorNameBn: d['nameBn'] as String?,
      doctorPhoto: d['photoUrl'] as String?,
      doctorSpecialtyBn: specs.isEmpty ? null : (specs.first['specialty'] as Map)['nameBn'] as String?,
      reason: (a?['reason'] as String?) ?? (cr?['reason'] as String?),
      agentNotes: cr?['notes'] as String?,
    );
  }
}

/// PAYMENT_PENDING · QUEUED · CONNECTED · TRANSFERRED · COMPLETED · CANCELLED · FAILED
class CallRequestModel {
  CallRequestModel({
    required this.id,
    required this.code,
    required this.status,
    required this.media,
    required this.channelName,
    required this.serviceFee,
    required this.platformFee,
    required this.totalAmount,
    this.queuePosition,
    this.agentName,
    this.doctorName,
  });

  final String id;
  final String code;
  final String status;
  final CallMediaType media;
  final String channelName;
  final int serviceFee;
  final int platformFee;
  final int totalAmount;
  final int? queuePosition;
  final String? agentName;
  final String? doctorName;

  factory CallRequestModel.fromJson(Map<String, dynamic> j) {
    final legs = (j['consultations'] as List? ?? []).cast<Map<String, dynamic>>();
    final live = legs.where((c) => c['status'] == 'ONGOING').toList();
    return CallRequestModel(
      id: j['id'] as String,
      code: j['code'] as String,
      status: j['status'] as String,
      media: parseMedia(j['media'] as String?),
      channelName: j['channelName'] as String,
      serviceFee: j['serviceFee'] as int,
      platformFee: j['platformFee'] as int,
      totalAmount: j['totalAmount'] as int,
      queuePosition: j['queuePosition'] as int?,
      agentName: (j['agent'] as Map?)?['name'] as String?,
      doctorName: live.isEmpty ? null : ((live.last['doctor'] as Map)['nameBn'] ?? (live.last['doctor'] as Map)['nameEn']) as String?,
    );
  }
}

class PaymentResult {
  PaymentResult({required this.id, required this.code, required this.status, required this.amount, this.trxId});
  final String id;
  final String code;
  final String status;
  final int amount;
  final String? trxId;

  factory PaymentResult.fromJson(Map<String, dynamic> j) => PaymentResult(
        id: j['id'] as String,
        code: j['code'] as String,
        status: j['status'] as String,
        amount: j['amount'] as int,
        trxId: j['trxId'] as String?,
      );
}

class DoctorMe {
  DoctorMe({
    required this.id,
    required this.nameEn,
    this.nameBn,
    this.photoUrl,
    this.designationBn,
    this.specialtyBn,
    required this.isAvailableNow,
    required this.isDemo,
    required this.todayAppointments,
    required this.completedCalls,
    this.ringing,
  });

  final String id;
  final String nameEn;
  final String? nameBn;
  final String? photoUrl;
  final String? designationBn;
  final String? specialtyBn;
  final bool isAvailableNow;
  final bool isDemo;
  final int todayAppointments;
  final int completedCalls;
  final Consultation? ringing;

  String get displayName => nameBn?.isNotEmpty == true ? nameBn! : nameEn;

  factory DoctorMe.fromJson(Map<String, dynamic> j) {
    final d = j['doctor'] as Map<String, dynamic>;
    final s = j['stats'] as Map<String, dynamic>;
    final specs = (d['specialties'] as List? ?? []).cast<Map<String, dynamic>>();
    return DoctorMe(
      id: d['id'] as String,
      nameEn: d['nameEn'] as String,
      nameBn: d['nameBn'] as String?,
      photoUrl: d['photoUrl'] as String?,
      designationBn: (d['designation'] as Map?)?['nameBn'] as String?,
      specialtyBn: specs.isEmpty ? null : (specs.first['specialty'] as Map)['nameBn'] as String?,
      isAvailableNow: d['isAvailableNow'] as bool,
      isDemo: d['isDemo'] as bool? ?? false,
      todayAppointments: s['todayAppointments'] as int,
      completedCalls: s['completedCalls'] as int,
      ringing: j['ringing'] == null ? null : Consultation.fromJson(j['ringing'] as Map<String, dynamic>),
    );
  }
}
