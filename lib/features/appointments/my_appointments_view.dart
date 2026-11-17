import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/models.dart';
import '../../data/repositories/call_repositories.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/common.dart';
import '../calls/call_launcher.dart';
import '../payments/payment_sheet.dart';

class MyAppointmentsController extends GetxController {
  final _repo = AppointmentRepository();
  static const tabs = ['upcoming', 'past', 'cancelled'];

  final lists = {for (final t in tabs) t: <Appointment>[].obs};
  final loading = {for (final t in tabs) t: true.obs};
  final errors = {for (final t in tabs) t: RxnString()};

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  Future<void> refreshAll() => Future.wait(tabs.map(load));

  Future<void> load(String tab) async {
    errors[tab]!.value = null;
    try {
      lists[tab]!.assignAll((await _repo.mine(tab)).items);
    } on ApiException catch (e) {
      errors[tab]!.value = e.message;
    } finally {
      loading[tab]!.value = false;
    }
  }

  Future<void> pay(BuildContext context, Appointment a) async {
    final result = await showPaymentSheet(
      amount: a.totalAmount,
      purpose: '${a.doctorDisplayName} · ${a.type.labelBn}',
      reference: a.code,
      pay: () => PaymentRepository().payAppointment(a.id),
    );
    if (result != null) {
      if (context.mounted) showSnack(context, 'পেমেন্ট সফল — বুকিং নিশ্চিত হয়েছে');
      await refreshAll();
    }
  }

  Future<void> cancel(BuildContext context, Appointment a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('বুকিং বাতিল করবেন?'),
        content: Text('${a.doctorDisplayName} — ${bnDate(a.scheduledAt)}'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('না')),
          TextButton(onPressed: () => Get.back(result: true), style: TextButton.styleFrom(foregroundColor: AppColors.danger), child: const Text('বাতিল করুন')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _repo.cancel(a.id);
      if (context.mounted) showSnack(context, 'বুকিং বাতিল হয়েছে');
      await refreshAll();
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }
}

class MyAppointmentsView extends GetView<MyAppointmentsController> {
  const MyAppointmentsView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('আমার অ্যাপয়েন্টমেন্ট'),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
            tabs: [Tab(text: 'আসন্ন'), Tab(text: 'সম্পন্ন'), Tab(text: 'বাতিল')],
          ),
        ),
        body: TabBarView(children: MyAppointmentsController.tabs.map((t) => _TabList(tab: t)).toList()),
      ),
    );
  }
}

class _TabList extends GetView<MyAppointmentsController> {
  const _TabList({required this.tab});
  final String tab;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.lists[tab]!;
      if (controller.loading[tab]!.value) {
        return ListView(padding: const EdgeInsets.all(20), children: List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: ShimmerBox(height: 150, radius: 18))));
      }
      if (controller.errors[tab]!.value != null) return ErrorState(message: controller.errors[tab]!.value!, onRetry: () => controller.load(tab));
      if (items.isEmpty) {
        return EmptyState(
          icon: Icons.event_note_rounded,
          title: switch (tab) { 'upcoming' => 'কোনো আসন্ন অ্যাপয়েন্টমেন্ট নেই', 'past' => 'এখনো কোনো পরামর্শ সম্পন্ন হয়নি', _ => 'কোনো বাতিল বুকিং নেই' },
          message: tab == 'upcoming' ? 'হোম থেকে ডাক্তার খুঁজে অ্যাপয়েন্টমেন্ট নিন।' : null,
        );
      }
      return RefreshIndicator(
        onRefresh: () => controller.load(tab),
        child: ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _AppointmentCard(
            a: items[i],
            onCancel: () => controller.cancel(context, items[i]),
            onPay: () => controller.pay(context, items[i]),
          ),
        ),
      );
    });
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.a, required this.onCancel, required this.onPay});
  final Appointment a;
  final VoidCallback onCancel;
  final VoidCallback onPay;

  static (String, Color, Color) _status(Appointment a) => switch (a.status) {
        AppointmentStatus.pendingPayment => ('পেমেন্ট বাকি', AppColors.warning, AppColors.warningSoft),
        AppointmentStatus.confirmed => ('নিশ্চিত', AppColors.info, AppColors.infoSoft),
        AppointmentStatus.completed => ('সম্পন্ন', AppColors.success, AppColors.successSoft),
        AppointmentStatus.cancelled => ('বাতিল', AppColors.danger, AppColors.dangerSoft),
        AppointmentStatus.noShow => ('উপস্থিত হননি', AppColors.textSecondary, AppColors.surfaceMuted),
        AppointmentStatus.expired => ('মেয়াদোত্তীর্ণ', AppColors.textSecondary, AppColors.surfaceMuted),
      };

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _status(a);
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            DoctorAvatar(name: a.doctorName, photoUrl: a.doctorPhoto, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.doctorDisplayName, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(a.doctorSpecialtyBn ?? '', style: const TextStyle(color: AppColors.primary, fontSize: 13)),
              ]),
            ),
            Pill(label, color: fg, background: bg),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.event_rounded, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text('${bnDate(a.scheduledAt)} · ${bnTime(a.scheduledAt)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.textPrimary))),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Icon(a.type == ConsultationType.chamber ? Icons.apartment_rounded : Icons.videocam_outlined, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Expanded(child: Text(a.chamberName ?? a.type.labelBn, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 10),
            Text(a.code, style: const TextStyle(fontSize: 12, color: AppColors.textMuted, letterSpacing: 0.4)),
            const SizedBox(width: 10),
            Text(taka(a.totalAmount), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ]),
          if (a.status == AppointmentStatus.pendingPayment) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: onCancel, style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42), foregroundColor: AppColors.danger), child: const Text('বাতিল'))),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onPay,
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(42), backgroundColor: const Color(0xFFE2136E)),
                  child: const Text('পেমেন্ট করুন'),
                ),
              ),
            ]),
          ],
          if (a.status == AppointmentStatus.confirmed && a.type.isOnline) ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => startAppointmentCall(
                context,
                appointmentId: a.id,
                doctorName: a.doctorDisplayName,
                doctorPhoto: a.doctorPhoto,
                subtitle: a.doctorSpecialtyBn,
              ),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              icon: Icon(a.type == ConsultationType.onlineVideo ? Icons.videocam_rounded : Icons.call_rounded),
              label: Text(a.type == ConsultationType.onlineVideo ? 'ভিডিও কল করুন' : 'অডিও কল করুন'),
            ),
          ],
        ]),
      ),
    );
  }
}
