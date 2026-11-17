import 'package:intl/intl.dart';

/// Bangladesh is UTC+6 all year (no DST), so a fixed offset is exact.
const _dhakaOffset = Duration(hours: 6);

DateTime toDhaka(DateTime utc) => utc.toUtc().add(_dhakaOffset);

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

/// 1250 → "১,২৫০"
String bnNumber(num n, {bool grouped = true}) {
  final s = grouped ? NumberFormat.decimalPattern('en_IN').format(n) : n.toString();
  return s.split('').map((c) {
    final d = int.tryParse(c);
    return d == null ? c : _bnDigits[d];
  }).join();
}

String taka(num n) => '৳${bnNumber(n)}';

const _bnMonths = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
const _bnDaysShort = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'];
const _bnDaysLong = ['সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার', 'রবিবার'];

/// DayOfWeek in API is 0 = Sunday … 6 = Saturday.
const bnWeekdayFromApi = ['রবিবার', 'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার'];

String bnDayShort(DateTime d) => _bnDaysShort[d.weekday - 1];
String bnDayLong(DateTime d) => _bnDaysLong[d.weekday - 1];
String bnMonth(DateTime d) => _bnMonths[d.month - 1];

/// "20 নভেম্বর, বৃহস্পতিবার"
String bnDate(DateTime utc) {
  final d = toDhaka(utc);
  return '${bnNumber(d.day, grouped: false)} ${bnMonth(d)}, ${bnDayLong(d)}';
}

/// "17:30" → "বিকাল ৫:৩০"
String bnTimeFromHHmm(String hhmm) {
  final parts = hhmm.split(':');
  final h = int.parse(parts[0]);
  final m = int.parse(parts[1]);
  final period = h < 5
      ? 'রাত'
      : h < 12
          ? 'সকাল'
          : h < 15
              ? 'দুপুর'
              : h < 18
                  ? 'বিকাল'
                  : h < 20
                      ? 'সন্ধ্যা'
                      : 'রাত';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$period ${bnNumber(h12, grouped: false)}:${bnNumber(m, grouped: false).padLeft(2, '০')}';
}

String bnTime(DateTime utc) {
  final d = toDhaka(utc);
  return bnTimeFromHHmm('${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}');
}

/// YYYY-MM-DD for the API from a Dhaka calendar date.
String apiDate(DateTime dhakaDate) => DateFormat('yyyy-MM-dd').format(dhakaDate);

String initials(String name) {
  final parts = name.replaceFirst(RegExp(r'^Dr\.?\s+', caseSensitive: false), '').split(RegExp(r'\s+'));
  return parts.take(2).map((p) => p.isEmpty ? '' : p[0]).join().toUpperCase();
}
