import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/common.dart';
import '../../calls/call_launcher.dart';
import '../../home/shell_view.dart';
import '../booking_controller.dart';

/// After the slot is reserved: pay → booking confirmed → (online) call the doctor.
class BookingSuccessView extends GetView<BookingController> {
  const BookingSuccessView({super.key});

  void _goToAppointments() {
    Get.offAllNamed(AppRoutes.shell);
    Future.delayed(const Duration(milliseconds: 50), () {
      if (Get.isRegistered<ShellController>()) Get.find<ShellController>().index.value = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = controller.appointment.value!;
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Get.offAllNamed(AppRoutes.shell);
      },
      child: Scaffold(
        body: SafeArea(
          child: Obx(() {
            final paid = controller.isPaid;
            final left = controller.holdLeft.value;
            final expired = !paid && left == Duration.zero;
            return ListView(padding: const EdgeInsets.fromLTRB(20, 32, 20, 24), children: [
              Center(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(paid),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(color: paid ? AppColors.successSoft : AppColors.warningSoft, shape: BoxShape.circle),
                    child: Icon(paid ? Icons.check_circle_rounded : Icons.hourglass_top_rounded, color: paid ? AppColors.success : AppColors.warning, size: 52),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(paid ? 'বুকিং নিশ্চিত হয়েছে!' : 'স্লট সংরক্ষিত হয়েছে', style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              if (paid)
                Text(
                  a.type.isOnline ? 'নির্ধারিত সময়ে নিচের বাটন থেকে ডাক্তারকে কল করুন।' : 'নির্ধারিত সময়ে চেম্বারে উপস্থিত থাকুন।',
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(color: AppColors.success, fontWeight: FontWeight.w600),
                )
              else
                Text(
                  expired
                      ? 'সংরক্ষণের সময় শেষ হয়েছে। আবার বুক করুন।'
                      : '${bnNumber(left.inMinutes, grouped: false)}:${bnNumber(left.inSeconds % 60, grouped: false).padLeft(2, '০')} মিনিটের মধ্যে পেমেন্ট সম্পন্ন করুন',
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(color: expired ? AppColors.danger : AppColors.warning, fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(children: [
                    Row(children: [
                      Text('বুকিং আইডি', style: t.bodyMedium),
                      const Spacer(),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: a.code));
                          showSnack(context, 'বুকিং আইডি কপি হয়েছে');
                        },
                        child: Row(children: [
                          Text(a.code, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.6, color: AppColors.textPrimary)),
                          const SizedBox(width: 6),
                          const Icon(Icons.copy_rounded, size: 16, color: AppColors.primary),
                        ]),
                      ),
                    ]),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
                    _row('ডাক্তার', a.doctorDisplayName),
                    _row('ধরন', a.type.labelBn),
                    _row('তারিখ', bnDate(a.scheduledAt)),
                    _row('সময়', bnTime(a.scheduledAt)),
                    if (a.chamberName != null) _row('চেম্বার', a.chamberName!),
                    _row('রোগী', a.patientName),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
                    _row(paid ? 'পরিশোধিত' : 'মোট পরিশোধযোগ্য', taka(a.totalAmount), bold: true),
                    if (paid && controller.payment.value!.trxId != null) _row('ট্রানজেকশন', controller.payment.value!.trxId!),
                  ]),
                ),
              ),
            ]);
          }),
        ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
          child: Obx(() {
            final paid = controller.isPaid;
            final expired = !paid && controller.holdLeft.value == Duration.zero;
            return Column(mainAxisSize: MainAxisSize.min, children: [
              if (!paid)
                ElevatedButton.icon(
                  onPressed: expired ? null : controller.pay,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE2136E)),
                  icon: const Icon(Icons.account_balance_wallet_rounded),
                  label: Text('বিকাশে ${taka(a.totalAmount)} পরিশোধ করুন'),
                )
              else if (a.type.isOnline)
                ElevatedButton.icon(
                  onPressed: () => startAppointmentCall(
                    context,
                    appointmentId: a.id,
                    doctorName: a.doctorDisplayName,
                    doctorPhoto: a.doctorPhoto,
                    subtitle: a.doctorSpecialtyBn,
                  ),
                  icon: Icon(a.type == ConsultationType.onlineVideo ? Icons.videocam_rounded : Icons.call_rounded),
                  label: Text(a.type == ConsultationType.onlineVideo ? 'ডাক্তারকে ভিডিও কল করুন' : 'ডাক্তারকে কল করুন'),
                ),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: _goToAppointments, child: const Text('আমার অ্যাপয়েন্টমেন্ট')),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14))),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(color: bold ? AppColors.primary : AppColors.textPrimary, fontWeight: bold ? FontWeight.w700 : FontWeight.w600, fontSize: bold ? 17 : 14)),
          ),
        ]),
      );
}
