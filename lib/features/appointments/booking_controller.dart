import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/call_models.dart';
import '../../data/models/models.dart';
import '../../data/repositories/call_repositories.dart';
import '../../data/repositories/repositories.dart';
import '../payments/payment_sheet.dart';

/// Holds state across the 4-step booking flow: slot → patient → checkout → success.
class BookingController extends GetxController {
  final _doctors = DoctorRepository();
  final _appointments = AppointmentRepository();

  late final DoctorCard doctor;
  late final ConsultationType type;

  // Step 1 — date & slot
  final dates = <AvailableDate>[].obs;
  final selectedDate = RxnString();
  final slots = <Slot>[].obs;
  final onLeave = false.obs;
  final selectedSlot = Rxn<Slot>();
  final loadingDates = true.obs;
  final loadingSlots = false.obs;
  final error = RxnString();

  // Step 2 — patient
  final nameCtrl = TextEditingController();
  final ageCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();
  final gender = RxnString();
  final forSelf = true.obs;

  // Step 3 — checkout
  final fee = Rxn<FeeBreakdown>();
  final submitting = false.obs;

  // Step 4 — result & payment
  final appointment = Rxn<Appointment>();
  final holdLeft = Duration.zero.obs;
  final payment = Rxn<PaymentResult>();
  Timer? _holdTimer;

  bool get isPaid => payment.value?.status == 'SUCCESS';

  /// Opens the bKash-style sheet; the server verifies and confirms the booking.
  Future<void> pay() async {
    final a = appointment.value;
    if (a == null) return;
    final result = await showPaymentSheet(
      amount: a.totalAmount,
      purpose: '${a.doctorDisplayName} · ${a.type.labelBn}',
      reference: a.code,
      pay: () => PaymentRepository().payAppointment(a.id),
    );
    if (result != null) {
      payment.value = result;
      _holdTimer?.cancel();
    }
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>;
    doctor = args['doctor'] as DoctorCard;
    type = args['type'] as ConsultationType;
    nameCtrl.text = Get.find<SessionService>().userName.value ?? '';
    loadDates();
  }

  Future<void> loadDates() async {
    loadingDates.value = true;
    error.value = null;
    try {
      dates.assignAll(await _doctors.availableDates(doctor.id, type));
      if (dates.isNotEmpty) await selectDate(dates.first.date);
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      loadingDates.value = false;
    }
  }

  Future<void> selectDate(String date) async {
    selectedDate.value = date;
    selectedSlot.value = null;
    loadingSlots.value = true;
    try {
      final res = await _doctors.slots(doctor.id, date, type);
      onLeave.value = res.onLeave;
      slots.assignAll(res.slots);
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      loadingSlots.value = false;
    }
  }

  /// Morning / afternoon / evening groups for the slot grid.
  Map<String, List<Slot>> get groupedSlots {
    final groups = <String, List<Slot>>{'সকাল': [], 'দুপুর': [], 'বিকাল ও সন্ধ্যা': [], 'রাত': []};
    for (final s in slots) {
      final h = int.parse(s.time.split(':')[0]);
      final key = h < 12 ? 'সকাল' : (h < 15 ? 'দুপুর' : (h < 20 ? 'বিকাল ও সন্ধ্যা' : 'রাত'));
      groups[key]!.add(s);
    }
    groups.removeWhere((_, v) => v.isEmpty);
    return groups;
  }

  void toPatientDetails() {
    if (selectedSlot.value == null) return;
    Get.toNamed(AppRoutes.patientDetails);
  }

  String? validatePatient() {
    if (nameCtrl.text.trim().length < 2) return 'রোগীর নাম লিখুন';
    final age = int.tryParse(ageCtrl.text.trim());
    if (ageCtrl.text.isNotEmpty && (age == null || age < 0 || age > 120)) return 'সঠিক বয়স লিখুন';
    return null;
  }

  Future<void> toCheckout() async {
    fee.value = null;
    Get.toNamed(AppRoutes.checkout);
    try {
      fee.value = await _appointments.quote(doctor.id, type);
    } on ApiException catch (e) {
      error.value = e.message;
    }
  }

  /// Reserves the slot on the server (PENDING_PAYMENT, held for a few minutes).
  Future<void> confirm() async {
    final slot = selectedSlot.value;
    if (slot == null || submitting.value) return;
    submitting.value = true;
    error.value = null;
    try {
      final a = await _appointments.create(
        doctorId: doctor.id,
        type: type,
        startAt: slot.startAt,
        patientName: nameCtrl.text.trim(),
        patientAge: int.tryParse(ageCtrl.text.trim()),
        patientGender: gender.value,
        reason: reasonCtrl.text.trim(),
      );
      appointment.value = a;
      _startHoldTimer(a.holdExpiresAt);
      // Keep the flow routes in the stack: this controller is bound to the slot route, and removing
      // that route would dispose it while the success screen still needs it. The success screen
      // blocks "back" and returns to Home with offAllNamed, which cleans everything up.
      Get.toNamed(AppRoutes.bookingSuccess);
    } on ApiException catch (e) {
      error.value = e.message;
      // Slot was taken meanwhile → go back and refresh slots.
      if (e.statusCode == 409 || e.statusCode == 400) {
        Get.until((r) => r.settings.name == AppRoutes.selectSlot);
        await selectDate(selectedDate.value!);
      }
    } finally {
      submitting.value = false;
    }
  }

  void _startHoldTimer(DateTime? expiresAt) {
    _holdTimer?.cancel();
    if (expiresAt == null) return;
    void tick() {
      final left = expiresAt.difference(DateTime.now());
      holdLeft.value = left.isNegative ? Duration.zero : left;
      if (left.isNegative) _holdTimer?.cancel();
    }

    tick();
    _holdTimer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  String get slotLabel {
    final s = selectedSlot.value;
    if (s == null) return '';
    return '${bnDate(s.startAt)} · ${bnTimeFromHHmm(s.time)}';
  }

  @override
  void onClose() {
    _holdTimer?.cancel();
    nameCtrl.dispose();
    ageCtrl.dispose();
    reasonCtrl.dispose();
    super.onClose();
  }
}
