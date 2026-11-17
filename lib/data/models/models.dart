// Plain immutable models parsed from the NestJS API. Times from the API are UTC ISO-8601.

enum ConsultationType { onlineAudio, onlineVideo, chamber }

extension ConsultationTypeX on ConsultationType {
  String get api => const {
        ConsultationType.onlineAudio: 'ONLINE_AUDIO',
        ConsultationType.onlineVideo: 'ONLINE_VIDEO',
        ConsultationType.chamber: 'CHAMBER',
      }[this]!;

  String get labelBn => const {
        ConsultationType.onlineAudio: 'অডিও কল',
        ConsultationType.onlineVideo: 'ভিডিও কল',
        ConsultationType.chamber: 'চেম্বার ভিজিট',
      }[this]!;

  bool get isOnline => this != ConsultationType.chamber;

  static ConsultationType parse(String v) => switch (v) {
        'ONLINE_AUDIO' => ConsultationType.onlineAudio,
        'ONLINE_VIDEO' => ConsultationType.onlineVideo,
        _ => ConsultationType.chamber,
      };
}

class Paged<T> {
  Paged({required this.items, required this.page, required this.total, required this.hasMore});
  final List<T> items;
  final int page;
  final int total;
  final bool hasMore;

  factory Paged.fromJson(Map<String, dynamic> j, T Function(Map<String, dynamic>) parse) => Paged(
        items: (j['items'] as List).map((e) => parse(e as Map<String, dynamic>)).toList(),
        page: j['page'] as int,
        total: j['total'] as int,
        hasMore: j['hasMore'] as bool,
      );
}

class Place {
  Place({required this.id, required this.nameEn, required this.nameBn});
  final int id;
  final String nameEn;
  final String nameBn;

  factory Place.fromJson(Map<String, dynamic> j) => Place(id: j['id'] as int, nameEn: j['nameEn'] as String, nameBn: j['nameBn'] as String);
  Map<String, dynamic> toJson() => {'id': id, 'nameEn': nameEn, 'nameBn': nameBn};
}

class DivisionTree extends Place {
  DivisionTree({required super.id, required super.nameEn, required super.nameBn, required this.districts});
  final List<Place> districts;

  factory DivisionTree.fromJson(Map<String, dynamic> j) => DivisionTree(
        id: j['id'] as int,
        nameEn: j['nameEn'] as String,
        nameBn: j['nameBn'] as String,
        districts: (j['districts'] as List).map((e) => Place.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

/// The user's chosen area. district == null means "whole division".
class SelectedLocation {
  SelectedLocation({required this.division, this.district});
  final Place division;
  final Place? district;

  String get labelBn => district != null ? '${district!.nameBn}, ${division.nameBn}' : '${division.nameBn} বিভাগ';

  Map<String, dynamic> toJson() => {'division': division.toJson(), 'district': district?.toJson()};
  factory SelectedLocation.fromJson(Map<String, dynamic> j) => SelectedLocation(
        division: Place.fromJson(j['division'] as Map<String, dynamic>),
        district: j['district'] == null ? null : Place.fromJson(j['district'] as Map<String, dynamic>),
      );
}

class Specialty {
  Specialty({required this.id, required this.nameEn, required this.nameBn, this.icon, this.description, this.doctorCount = 0});
  final int id;
  final String nameEn;
  final String nameBn;
  final String? icon;
  final String? description;
  final int doctorCount;

  factory Specialty.fromJson(Map<String, dynamic> j) => Specialty(
        id: j['id'] as int,
        nameEn: j['nameEn'] as String,
        nameBn: j['nameBn'] as String,
        icon: j['icon'] as String?,
        description: j['description'] as String?,
        doctorCount: (j['doctorCount'] as int?) ?? 0,
      );
}

class DoctorCard {
  DoctorCard({
    required this.id,
    required this.nameEn,
    this.nameBn,
    this.photoUrl,
    this.degrees,
    required this.experienceYears,
    required this.onlineFee,
    required this.chamberFee,
    required this.ratingAvg,
    required this.ratingCount,
    required this.types,
    required this.isAvailableNow,
    required this.isDemo,
    required this.isVerified,
    this.designationBn,
    this.designationEn,
    required this.specialtiesBn,
    required this.specialtiesEn,
    this.chamberName,
    this.districtBn,
  });

  final String id;
  final String nameEn;
  final String? nameBn;
  final String? photoUrl;
  final String? degrees;
  final int experienceYears;
  final int onlineFee;
  final int chamberFee;
  final double ratingAvg;
  final int ratingCount;
  final List<ConsultationType> types;
  final bool isAvailableNow;
  final bool isDemo;
  final bool isVerified;
  final String? designationBn;
  final String? designationEn;
  final List<String> specialtiesBn;
  final List<String> specialtiesEn;
  final String? chamberName;
  final String? districtBn;

  String get displayName => nameBn?.isNotEmpty == true ? nameBn! : nameEn;
  bool get offersOnline => types.any((t) => t.isOnline);
  bool get offersChamber => types.contains(ConsultationType.chamber);
  int get lowestFee => offersOnline && offersChamber ? (onlineFee < chamberFee ? onlineFee : chamberFee) : (offersOnline ? onlineFee : chamberFee);

  factory DoctorCard.fromJson(Map<String, dynamic> j) {
    final specs = (j['specialties'] as List? ?? []).map((e) => (e as Map<String, dynamic>)['specialty'] as Map<String, dynamic>).toList();
    final chambers = (j['chambers'] as List? ?? []).cast<Map<String, dynamic>>();
    final designation = j['designation'] as Map<String, dynamic>?;
    return DoctorCard(
      id: j['id'] as String,
      nameEn: j['nameEn'] as String,
      nameBn: j['nameBn'] as String?,
      photoUrl: j['photoUrl'] as String?,
      degrees: j['degrees'] as String?,
      experienceYears: j['experienceYears'] as int,
      onlineFee: j['onlineFee'] as int,
      chamberFee: j['chamberFee'] as int,
      ratingAvg: (j['ratingAvg'] as num).toDouble(),
      ratingCount: j['ratingCount'] as int,
      types: (j['consultationTypes'] as List).map((e) => ConsultationTypeX.parse(e as String)).toList(),
      isAvailableNow: j['isAvailableNow'] as bool? ?? false,
      isDemo: j['isDemo'] as bool? ?? false,
      isVerified: j['verificationStatus'] == 'VERIFIED',
      designationBn: designation?['nameBn'] as String?,
      designationEn: designation?['nameEn'] as String?,
      specialtiesBn: specs.map((s) => s['nameBn'] as String).toList(),
      specialtiesEn: specs.map((s) => s['nameEn'] as String).toList(),
      chamberName: chambers.isEmpty ? null : ((chambers.first['hospital'] as Map?)?['nameBn'] as String? ?? chambers.first['name'] as String),
      districtBn: chambers.isEmpty ? null : (chambers.first['district'] as Map)['nameBn'] as String,
    );
  }
}

class ChamberInfo {
  ChamberInfo({required this.id, required this.name, this.address, this.districtBn, this.hospitalBn});
  final String id;
  final String name;
  final String? address;
  final String? districtBn;
  final String? hospitalBn;

  factory ChamberInfo.fromJson(Map<String, dynamic> j) => ChamberInfo(
        id: j['id'] as String,
        name: j['name'] as String,
        address: j['address'] as String?,
        districtBn: (j['district'] as Map?)?['nameBn'] as String?,
        hospitalBn: (j['hospital'] as Map?)?['nameBn'] as String?,
      );
}

class ScheduleBlock {
  ScheduleBlock({required this.type, required this.dayOfWeek, required this.startTime, required this.endTime, this.chamberId});
  final ConsultationType type;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final String? chamberId;

  factory ScheduleBlock.fromJson(Map<String, dynamic> j) => ScheduleBlock(
        type: ConsultationTypeX.parse(j['type'] as String),
        dayOfWeek: j['dayOfWeek'] as int,
        startTime: j['startTime'] as String,
        endTime: j['endTime'] as String,
        chamberId: j['chamberId'] as String?,
      );
}

class DoctorDetail {
  DoctorDetail({required this.card, this.bio, required this.languages, this.bmdcNumber, required this.chambers, required this.schedules});
  final DoctorCard card;
  final String? bio;
  final List<String> languages;
  final String? bmdcNumber;
  final List<ChamberInfo> chambers;
  final List<ScheduleBlock> schedules;

  factory DoctorDetail.fromJson(Map<String, dynamic> j) => DoctorDetail(
        card: DoctorCard.fromJson(j),
        bio: j['bio'] as String?,
        languages: (j['languages'] as List? ?? []).cast<String>(),
        bmdcNumber: j['bmdcNumber'] as String?,
        chambers: (j['chambers'] as List? ?? []).map((e) => ChamberInfo.fromJson(e as Map<String, dynamic>)).toList(),
        schedules: (j['schedules'] as List? ?? []).map((e) => ScheduleBlock.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class Slot {
  Slot({required this.startAt, required this.time, required this.endTime, required this.available, this.chamberName});
  final DateTime startAt;
  final String time;
  final String endTime;
  final bool available;
  final String? chamberName;

  factory Slot.fromJson(Map<String, dynamic> j) => Slot(
        startAt: DateTime.parse(j['startAt'] as String),
        time: j['time'] as String,
        endTime: j['endTime'] as String,
        available: j['available'] as bool,
        chamberName: j['chamberName'] as String?,
      );
}

class AvailableDate {
  AvailableDate({required this.date, required this.freeSlots});
  final String date;
  final int freeSlots;
  factory AvailableDate.fromJson(Map<String, dynamic> j) => AvailableDate(date: j['date'] as String, freeSlots: j['freeSlots'] as int);
}

class FeeBreakdown {
  FeeBreakdown({required this.serviceFee, required this.platformFee, required this.total});
  final int serviceFee;
  final int platformFee;
  final int total;
  factory FeeBreakdown.fromJson(Map<String, dynamic> j) =>
      FeeBreakdown(serviceFee: j['serviceFee'] as int, platformFee: j['platformFee'] as int, total: j['total'] as int);
}

enum AppointmentStatus { pendingPayment, confirmed, completed, cancelled, noShow, expired }

class Appointment {
  Appointment({
    required this.id,
    required this.code,
    required this.type,
    required this.status,
    required this.scheduledAt,
    this.holdExpiresAt,
    required this.patientName,
    required this.serviceFee,
    required this.platformFee,
    required this.totalAmount,
    required this.doctorName,
    this.doctorNameBn,
    this.doctorPhoto,
    this.doctorSpecialtyBn,
    this.doctorDesignationBn,
    required this.doctorIsDemo,
    this.chamberName,
    this.chamberDistrictBn,
  });

  final String id;
  final String code;
  final ConsultationType type;
  final AppointmentStatus status;
  final DateTime scheduledAt;
  final DateTime? holdExpiresAt;
  final String patientName;
  final int serviceFee;
  final int platformFee;
  final int totalAmount;
  final String doctorName;
  final String? doctorNameBn;
  final String? doctorPhoto;
  final String? doctorSpecialtyBn;
  final String? doctorDesignationBn;
  final bool doctorIsDemo;
  final String? chamberName;
  final String? chamberDistrictBn;

  String get doctorDisplayName => doctorNameBn?.isNotEmpty == true ? doctorNameBn! : doctorName;

  static AppointmentStatus _status(String s) => switch (s) {
        'PENDING_PAYMENT' => AppointmentStatus.pendingPayment,
        'CONFIRMED' => AppointmentStatus.confirmed,
        'COMPLETED' => AppointmentStatus.completed,
        'CANCELLED' => AppointmentStatus.cancelled,
        'NO_SHOW' => AppointmentStatus.noShow,
        _ => AppointmentStatus.expired,
      };

  factory Appointment.fromJson(Map<String, dynamic> j) {
    final d = j['doctor'] as Map<String, dynamic>;
    final specs = (d['specialties'] as List? ?? []).cast<Map<String, dynamic>>();
    final chamber = j['chamber'] as Map<String, dynamic>?;
    return Appointment(
      id: j['id'] as String,
      code: j['code'] as String,
      type: ConsultationTypeX.parse(j['type'] as String),
      status: _status(j['status'] as String),
      scheduledAt: DateTime.parse(j['scheduledAt'] as String),
      holdExpiresAt: j['holdExpiresAt'] == null ? null : DateTime.parse(j['holdExpiresAt'] as String),
      patientName: j['patientName'] as String,
      serviceFee: j['serviceFee'] as int,
      platformFee: j['platformFee'] as int,
      totalAmount: j['totalAmount'] as int,
      doctorName: d['nameEn'] as String,
      doctorNameBn: d['nameBn'] as String?,
      doctorPhoto: d['photoUrl'] as String?,
      doctorIsDemo: d['isDemo'] as bool? ?? false,
      doctorDesignationBn: (d['designation'] as Map?)?['nameBn'] as String?,
      doctorSpecialtyBn: specs.isEmpty ? null : (specs.first['specialty'] as Map)['nameBn'] as String,
      chamberName: chamber?['name'] as String?,
      chamberDistrictBn: (chamber?['district'] as Map?)?['nameBn'] as String?,
    );
  }
}

class UserProfile {
  UserProfile({required this.id, this.phone, this.name, this.email, this.gender, this.dateOfBirth});
  final String id;
  final String? phone;
  final String? name;
  final String? email;
  final String? gender;
  final DateTime? dateOfBirth;

  factory UserProfile.fromJson(Map<String, dynamic> j) {
    final p = j['patient'] as Map<String, dynamic>?;
    return UserProfile(
      id: j['id'] as String,
      phone: j['phone'] as String?,
      name: j['name'] as String?,
      email: j['email'] as String?,
      gender: p?['gender'] as String?,
      dateOfBirth: p?['dateOfBirth'] == null ? null : DateTime.parse(p!['dateOfBirth'] as String),
    );
  }
}
