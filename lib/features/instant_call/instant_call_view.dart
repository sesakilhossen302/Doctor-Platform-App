import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/realtime_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/call_models.dart';
import '../../data/models/models.dart';
import '../../data/repositories/call_repositories.dart';
import '../../shared/widgets/common.dart';
import '../calls/call_controller.dart';
import '../payments/payment_sheet.dart';

/// Instant call through the call center: choose audio/video → pay → wait in queue →
/// an agent answers (support, no diagnosis) → may transfer to a doctor in the same call.
class InstantCallController extends GetxController {
  final _repo = CallCenterRepository();
  final reasonCtrl = TextEditingController();
  final media = CallMediaType.audio.obs;
  final fee = Rxn<FeeBreakdown>();
  final request = Rxn<CallRequestModel>();
  final busy = false.obs;
  final error = RxnString();
  StreamSubscription? _sub;
  Timer? _poll;
  bool _inCall = false;

  @override
  void onInit() {
    super.onInit();
    _repo.quote().then((f) => fee.value = f).catchError((Object e) {
      error.value = e is ApiException ? e.message : '$e';
      return FeeBreakdown(serviceFee: 0, platformFee: 0, total: 0);
    });
    _sub = Get.find<RealtimeService>().on('callrequest:status').listen((e) {
      if (e.data['id'] == request.value?.id) refreshStatus();
    });
  }

  Future<void> payAndQueue() async {
    busy.value = true;
    error.value = null;
    try {
      final r = await _repo.create(media: media.value, reason: reasonCtrl.text.trim());
      request.value = r;
      if (r.status == 'PAYMENT_PENDING') {
        final paid = await showPaymentSheet(
          amount: r.totalAmount,
          purpose: 'ইনস্ট্যান্ট কল · কল সেন্টার',
          reference: r.code,
          pay: () => PaymentRepository().payCallRequest(r.id),
        );
        if (paid == null) return;
      }
      await refreshStatus();
      _poll ??= Timer.periodic(const Duration(seconds: 6), (_) => refreshStatus());
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      busy.value = false;
    }
  }

  Future<void> refreshStatus() async {
    final current = request.value;
    if (current == null) return;
    try {
      final r = await _repo.get(current.id);
      request.value = r;
      if ((r.status == 'CONNECTED' || r.status == 'TRANSFERRED') && !_inCall) _joinCall(r);
      if (r.status == 'COMPLETED' || r.status == 'CANCELLED') _poll?.cancel();
    } catch (_) {}
  }

  Future<void> _joinCall(CallRequestModel r) async {
    _inCall = true;
    await Get.toNamed(
      AppRoutes.call,
      arguments: CallArgs(
        channel: r.channelName,
        media: r.media,
        peerName: 'কল সেন্টার',
        peerSubtitle: 'সাপোর্ট এজেন্ট · প্রয়োজনে ডাক্তারের সাথে যুক্ত করবেন',
        callRequestId: r.id,
        waitingText: 'এজেন্টের সাথে সংযোগ হচ্ছে…',
      ),
    );
    await refreshStatus();
  }

  Future<void> cancel() async {
    final r = request.value;
    if (r == null) return;
    try {
      await _repo.cancel(r.id);
    } catch (_) {}
    _poll?.cancel();
    Get.back();
  }

  @override
  void onClose() {
    _sub?.cancel();
    _poll?.cancel();
    reasonCtrl.dispose();
    super.onClose();
  }
}

class InstantCallView extends GetView<InstantCallController> {
  const InstantCallView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final r = controller.request.value;
      final waiting = r != null && r.status != 'PAYMENT_PENDING';
      return Scaffold(
        appBar: AppBar(title: const Text('এখনই কথা বলুন')),
        body: waiting ? _Waiting(c: controller, r: r) : _Form(c: controller),
      );
    });
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.c});
  final InstantCallController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(20)),
        child: const Row(children: [
          Icon(Icons.support_agent_rounded, color: Colors.white, size: 40),
          SizedBox(width: 14),
          Expanded(
            child: Text('আমাদের কল সেন্টার এজেন্ট আপনার সমস্যা শুনে সঠিক ডাক্তারের সাথে একই কলে যুক্ত করে দেবেন।',
                style: TextStyle(color: Colors.white, fontSize: 14.5, height: 1.5)),
          ),
        ]),
      ),
      const SizedBox(height: 22),
      Text('কলের ধরন', style: t.titleSmall),
      const SizedBox(height: 10),
      Obx(() => Row(children: [
            Expanded(child: _MediaOption(icon: Icons.call_rounded, label: 'অডিও কল', selected: c.media.value == CallMediaType.audio, onTap: () => c.media.value = CallMediaType.audio)),
            const SizedBox(width: 12),
            Expanded(child: _MediaOption(icon: Icons.videocam_rounded, label: 'ভিডিও কল', selected: c.media.value == CallMediaType.video, onTap: () => c.media.value = CallMediaType.video)),
          ])),
      const SizedBox(height: 20),
      Text('সংক্ষেপে সমস্যা', style: t.titleSmall),
      const SizedBox(height: 8),
      TextField(controller: c.reasonCtrl, maxLines: 3, maxLength: 500, decoration: const InputDecoration(hintText: 'যেমন: ২ দিন ধরে জ্বর, কোন ডাক্তার দেখাব বুঝতে পারছি না')),
      const SizedBox(height: 4),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Obx(() {
            final f = c.fee.value;
            if (f == null) return const Column(children: [ShimmerBox(height: 16), SizedBox(height: 10), ShimmerBox(height: 16)]);
            return Column(children: [
              _row('সেবা ফি', taka(f.serviceFee)),
              const SizedBox(height: 8),
              _row('প্ল্যাটফর্ম ফি', taka(f.platformFee)),
              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
              Row(children: [
                Text('মোট', style: t.titleMedium),
                const Spacer(),
                Text(taka(f.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ]),
            ]);
          }),
        ),
      ),
      const SizedBox(height: 14),
      const EmergencyBanner(),
      const SizedBox(height: 8),
      Text('কল সেন্টার জরুরি সেবা নয় এবং এজেন্ট রোগ নির্ণয় বা ওষুধ দেবেন না।', style: t.bodySmall),
      Obx(() => c.error.value == null
          ? const SizedBox(height: 16)
          : Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(c.error.value!, style: const TextStyle(color: AppColors.danger)))),
      Obx(() => ElevatedButton(
            onPressed: c.busy.value || c.fee.value == null ? null : c.payAndQueue,
            child: c.busy.value
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Text(c.fee.value == null ? 'পরিশোধ করে কল করুন' : 'পরিশোধ করে কল করুন · ${taka(c.fee.value!.total)}'),
          )),
    ]);
  }

  Widget _row(String label, String value) => Row(children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]);
}

class _MediaOption extends StatelessWidget {
  const _MediaOption({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: Column(children: [
          Icon(icon, color: selected ? AppColors.primary : AppColors.textSecondary, size: 30),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.textPrimary)),
        ]),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.c, required this.r});
  final InstantCallController c;
  final CallRequestModel r;

  @override
  Widget build(BuildContext context) {
    final done = r.status == 'COMPLETED' || r.status == 'CANCELLED';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const Spacer(),
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(color: done ? AppColors.successSoft : AppColors.primarySoft, shape: BoxShape.circle),
          child: Icon(done ? Icons.check_rounded : Icons.support_agent_rounded, size: 60, color: done ? AppColors.success : AppColors.primary),
        ),
        const SizedBox(height: 24),
        Text(
          done ? 'কল শেষ হয়েছে' : (r.status == 'QUEUED' ? 'আপনি লাইনে আছেন' : 'সংযোগ হচ্ছে…'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        if (r.status == 'QUEUED')
          Text(
            r.queuePosition == null ? 'একজন এজেন্ট শীঘ্রই আপনার কল ধরবেন' : 'আপনার আগে ${bnNumber((r.queuePosition ?? 1) - 1)} জন আছেন। এজেন্ট কল ধরলেই স্ক্রিন বদলে যাবে।',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5),
          ),
        if (done) const Text('আমাদের সেবা নেওয়ার জন্য ধন্যবাদ।', style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 18),
        Pill('রেফারেন্স ${r.code}'),
        if (!done) ...[
          const SizedBox(height: 28),
          const SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 2.6)),
        ],
        const Spacer(),
        if (r.status == 'QUEUED') OutlinedButton(onPressed: c.cancel, child: const Text('কল বাতিল করুন')),
        if (r.status == 'CONNECTED' || r.status == 'TRANSFERRED') ElevatedButton(onPressed: c.refreshStatus, child: const Text('কলে ফিরে যান')),
        if (done) ElevatedButton(onPressed: () => Get.back(), child: const Text('হোমে ফিরুন')),
      ]),
    );
  }
}
