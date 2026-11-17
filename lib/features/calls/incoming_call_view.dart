import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/realtime_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/call_models.dart';
import '../../data/repositories/call_repositories.dart';
import '../../shared/widgets/common.dart';
import 'call_controller.dart';

/// Doctor side: a patient (or a call-center transfer) is calling.
class IncomingCallView extends StatefulWidget {
  const IncomingCallView({super.key});
  @override
  State<IncomingCallView> createState() => _IncomingCallViewState();
}

class _IncomingCallViewState extends State<IncomingCallView> {
  final Consultation call = Get.arguments as Consultation;
  final _repo = CallRepository();
  StreamSubscription? _sub;
  Timer? _buzz;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _buzz = Timer.periodic(const Duration(milliseconds: 1400), (_) => HapticFeedback.heavyImpact());
    _sub = Get.find<RealtimeService>().on('call:status').listen((e) {
      if (e.data['id'] != call.id) return;
      final s = e.data['status'];
      if (s == 'CANCELLED' || s == 'MISSED' || s == 'ENDED') {
        Get.back();
        Get.snackbar('কল শেষ', s == 'MISSED' ? 'কলটি মিস হয়েছে' : 'রোগী কল কেটে দিয়েছেন', snackPosition: SnackPosition.BOTTOM);
      }
    });
  }

  @override
  void dispose() {
    _buzz?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      final c = await _repo.accept(call.id);
      _buzz?.cancel();
      Get.offNamed(
        AppRoutes.call,
        arguments: CallArgs(
          channel: c.channelName,
          media: c.media,
          peerName: c.patientName,
          peerSubtitle: c.callRequestId != null ? 'কল সেন্টার থেকে ট্রান্সফার' : 'অ্যাপয়েন্টমেন্ট কল',
          consultationId: c.id,
          waitingText: 'রোগীর সাথে সংযোগ হচ্ছে…',
        ),
      );
    } on ApiException catch (e) {
      Get.back();
      Get.snackbar('কল ধরা যায়নি', e.message, snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _reject() async {
    setState(() => _busy = true);
    try {
      await _repo.reject(call.id);
    } catch (_) {}
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = call.media == CallMediaType.video;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0D8478), Color(0xFF0B1220)])),
          child: SafeArea(
            child: Column(children: [
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(isVideo ? Icons.videocam_rounded : Icons.call_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Text(isVideo ? 'ভিডিও কল আসছে' : 'অডিও কল আসছে', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 40),
              DoctorAvatar(name: call.patientName, size: 112),
              const SizedBox(height: 20),
              Text(call.patientName, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(call.callRequestId != null ? 'কল সেন্টার থেকে ট্রান্সফার' : 'অ্যাপয়েন্টমেন্টের রোগী', style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
              if (call.reason != null || call.agentNotes != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(32, 24, 32, 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (call.reason != null) Text('সমস্যা: ${call.reason}', style: const TextStyle(color: Colors.white, height: 1.5)),
                    if (call.agentNotes != null) ...[
                      const SizedBox(height: 6),
                      Text('এজেন্টের নোট: ${call.agentNotes}', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), height: 1.5, fontSize: 13)),
                    ],
                  ]),
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(48, 0, 48, 48),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  _action(Icons.call_end_rounded, 'বাতিল', const Color(0xFFDC2626), _busy ? null : _reject),
                  _action(isVideo ? Icons.videocam_rounded : Icons.call_rounded, 'ধরুন', AppColors.success, _busy ? null : _accept),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _action(IconData icon, String label, Color color, VoidCallback? onTap) => Column(children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 76, height: 76, child: Icon(icon, color: Colors.white, size: 34))),
        ),
        const SizedBox(height: 10),
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ]);
}
