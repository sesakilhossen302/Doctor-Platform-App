import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/realtime_service.dart';
import '../../core/services/session_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/call_models.dart';
import '../../data/models/models.dart';
import '../../data/repositories/call_repositories.dart';
import '../../shared/widgets/common.dart';

/// Doctor app home: go online/offline, see today's & upcoming paid appointments,
/// recent calls, and receive incoming calls in real time.
class DoctorHomeController extends GetxController {
  final _repo = DoctorPortalRepository();
  final me = Rxn<DoctorMe>();
  final upcoming = <Appointment>[].obs;
  final calls = <Consultation>[].obs;
  final loading = true.obs;
  final error = RxnString();
  final toggling = false.obs;
  StreamSubscription? _sub;

  @override
  void onInit() {
    super.onInit();
    _sub = Get.find<RealtimeService>().on('call:incoming').listen((e) => _showIncoming(Consultation.fromJson(e.data)));
    load();
  }

  Future<void> load() async {
    error.value = null;
    try {
      final results = await Future.wait([_repo.me(), _repo.appointments('upcoming'), _repo.consultations()]);
      me.value = results[0] as DoctorMe;
      upcoming.assignAll(results[1] as List<Appointment>);
      calls.assignAll(results[2] as List<Consultation>);
      // A call may have started ringing while the app was closed.
      final ringing = me.value!.ringing;
      if (ringing != null) _showIncoming(ringing);
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      loading.value = false;
    }
  }

  void _showIncoming(Consultation c) {
    final route = Get.currentRoute;
    if (route == AppRoutes.incomingCall || route == AppRoutes.call) return; // already busy
    Get.toNamed(AppRoutes.incomingCall, arguments: c)?.then((_) => load());
  }

  Future<void> setAvailable(bool v) async {
    final current = me.value;
    if (current == null) return;
    toggling.value = true;
    try {
      await _repo.setAvailability(v);
      await load();
    } on ApiException catch (e) {
      Get.snackbar('সমস্যা', e.message, snackPosition: SnackPosition.BOTTOM);
    } finally {
      toggling.value = false;
    }
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}

class DoctorHomeView extends GetView<DoctorHomeController> {
  const DoctorHomeView({super.key});

  Future<void> _logout() async {
    await Get.find<SessionService>().logout();
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        if (controller.loading.value) return const Center(child: CircularProgressIndicator());
        if (controller.error.value != null && controller.me.value == null) {
          return SafeArea(
            child: Column(children: [
              Expanded(child: ErrorState(message: controller.error.value!, onRetry: controller.load)),
              TextButton(onPressed: _logout, child: const Text('লগ আউট')),
            ]),
          );
        }
        final d = controller.me.value!;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(padding: EdgeInsets.zero, children: [
            _Header(d: d, controller: controller, onLogout: _logout),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(children: [
                Expanded(child: _Stat(icon: Icons.event_available_rounded, value: bnNumber(d.todayAppointments), label: 'আজকের অ্যাপয়েন্টমেন্ট', color: AppColors.primary)),
                const SizedBox(width: 12),
                Expanded(child: _Stat(icon: Icons.call_rounded, value: bnNumber(d.completedCalls), label: 'সম্পন্ন কল', color: AppColors.info)),
              ]),
            ),
            const SectionHeader('আসন্ন অ্যাপয়েন্টমেন্ট'),
            if (controller.upcoming.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Card(child: Padding(padding: EdgeInsets.all(20), child: Text('কোনো আসন্ন অ্যাপয়েন্টমেন্ট নেই', style: TextStyle(color: AppColors.textSecondary)))))
            else
              ...controller.upcoming.map((a) => Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: _AppointmentTile(a: a))),
            const SectionHeader('সাম্প্রতিক কল'),
            if (controller.calls.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Card(child: Padding(padding: EdgeInsets.all(20), child: Text('এখনো কোনো কল নেই', style: TextStyle(color: AppColors.textSecondary)))))
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Card(
                  child: Column(children: [
                    for (var i = 0; i < controller.calls.length; i++) ...[
                      if (i > 0) const Divider(indent: 64),
                      _CallTile(c: controller.calls[i]),
                    ],
                  ]),
                ),
              ),
            const SizedBox(height: 32),
          ]),
        );
      }),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.d, required this.controller, required this.onLogout});
  final DoctorMe d;
  final DoctorHomeController controller;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 12, 22),
      decoration: const BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('ডাক্তার অ্যাপ', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
          const Spacer(),
          Obx(() => Icon(Icons.circle, size: 10, color: Get.find<RealtimeService>().connected.value ? const Color(0xFF4ADE80) : Colors.white38)),
          IconButton(onPressed: onLogout, icon: const Icon(Icons.logout_rounded, color: Colors.white), tooltip: 'লগ আউট'),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: DoctorAvatar(name: d.nameEn, photoUrl: d.photoUrl, size: 60),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.displayName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
              Text([d.designationBn, d.specialtyBn].whereType<String>().join(' · '), style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
              if (d.isDemo) const Padding(padding: EdgeInsets.only(top: 6), child: DemoBadge()),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(shape: BoxShape.circle, color: d.isAvailableNow ? AppColors.success : AppColors.textMuted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.isAvailableNow ? 'আপনি অনলাইনে আছেন' : 'আপনি অফলাইনে আছেন', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                Text(d.isAvailableNow ? 'রোগী ও কল সেন্টার আপনাকে কল করতে পারবে' : 'ইনস্ট্যান্ট কল আসবে না', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              ]),
            ),
            Obx(() => Switch(value: d.isAvailableNow, onChanged: controller.toggling.value ? null : controller.setAvailable)),
          ]),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label, required this.color});
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({required this.a});
  final Appointment a;

  @override
  Widget build(BuildContext context) {
    final online = a.type != ConsultationType.chamber;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text(bnNumber(toDhaka(a.scheduledAt).day), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary)),
              Text(bnMonth(toDhaka(a.scheduledAt)), style: const TextStyle(fontSize: 11, color: AppColors.primary)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.patientName, style: Theme.of(context).textTheme.titleSmall),
              Text('${bnTime(a.scheduledAt)} · ${a.type.labelBn}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ]),
          ),
          Icon(online ? Icons.videocam_outlined : Icons.apartment_rounded, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}

class _CallTile extends StatelessWidget {
  const _CallTile({required this.c});
  final Consultation c;

  static const _labels = {
    'ENDED': ('সম্পন্ন', AppColors.success),
    'MISSED': ('মিসড', AppColors.danger),
    'REJECTED': ('বাতিল', AppColors.danger),
    'CANCELLED': ('কেটে গেছে', AppColors.textMuted),
    'ONGOING': ('চলছে', AppColors.info),
    'RINGING': ('রিং হচ্ছে', AppColors.warning),
  };

  @override
  Widget build(BuildContext context) {
    final (label, color) = _labels[c.status] ?? (c.status, AppColors.textMuted);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(c.media == CallMediaType.video ? Icons.videocam_rounded : Icons.call_rounded, color: color, size: 20),
      ),
      title: Text(c.patientName, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(c.callRequestId != null ? 'কল সেন্টার ট্রান্সফার' : 'অ্যাপয়েন্টমেন্ট'),
      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
        if (c.durationSec != null) Text('${bnNumber((c.durationSec! / 60).ceil())} মিনিট', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ]),
    );
  }
}
