import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/common.dart';
import '../booking_controller.dart';
import 'booking_widgets.dart';

class CheckoutView extends GetView<BookingController> {
  const CheckoutView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('বুকিং নিশ্চিত করুন')),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const BookingSteps(current: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            BookingDoctorSummary(doctor: controller.doctor, type: controller.type),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _row(Icons.event_rounded, 'তারিখ ও সময়', controller.slotLabel),
                  if (controller.selectedSlot.value?.chamberName != null) _row(Icons.apartment_rounded, 'চেম্বার', controller.selectedSlot.value!.chamberName!),
                  _row(Icons.person_outline_rounded, 'রোগী', [
                    controller.nameCtrl.text.trim(),
                    if (controller.ageCtrl.text.isNotEmpty) '${bnNumber(int.parse(controller.ageCtrl.text))} বছর',
                  ].join(', ')),
                ]),
              ),
            ),
            const SizedBox(height: 22),
            Text('ফি-এর বিবরণ', style: t.titleMedium),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Obx(() {
                  final f = controller.fee.value;
                  if (f == null) {
                    return const Column(children: [ShimmerBox(height: 16), SizedBox(height: 12), ShimmerBox(height: 16), SizedBox(height: 16), ShimmerBox(height: 22)]);
                  }
                  return Column(children: [
                    _feeRow('পরামর্শ ফি', taka(f.serviceFee)),
                    const SizedBox(height: 10),
                    _feeRow('প্ল্যাটফর্ম ফি', taka(f.platformFee)),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
                    Row(children: [
                      Text('মোট', style: t.titleMedium),
                      const Spacer(),
                      Text(taka(f.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ]),
                  ]);
                }),
              ),
            ),
            const SizedBox(height: 22),
            Text('পেমেন্ট পদ্ধতি', style: t.titleMedium),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary, width: 1.6),
              ),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: const Color(0xFFE2136E), borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: const Text('b', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('বিকাশ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text('পরের ধাপে বিকাশে পেমেন্ট করবেন', style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                  ]),
                ),
                const Icon(Icons.radio_button_checked_rounded, color: AppColors.primary),
              ]),
            ),
            const SizedBox(height: 14),
            Obx(() => controller.error.value == null
                ? const SizedBox.shrink()
                : Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(controller.error.value!, style: const TextStyle(color: AppColors.danger)),
                  )),
            const SizedBox(height: 8),
            Text('“নিশ্চিত করুন” চাপলে স্লটটি কয়েক মিনিটের জন্য আপনার নামে সংরক্ষিত থাকবে। পেমেন্ট সম্পন্ন হলেই বুকিং নিশ্চিত হবে।', style: t.bodySmall?.copyWith(height: 1.5)),
          ]),
        ),
      ]),
      bottomNavigationBar: Obx(() => BottomAction(
            child: ElevatedButton(
              onPressed: controller.fee.value == null || controller.submitting.value ? null : controller.confirm,
              child: controller.submitting.value
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Text(controller.fee.value == null ? 'নিশ্চিত করুন' : 'নিশ্চিত করুন · ${taka(controller.fee.value!.total)}'),
            ),
          )),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: AppColors.textMuted),
        const SizedBox(width: 10),
        SizedBox(width: 92, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5))),
        Expanded(child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14))),
      ]),
    );
  }

  Widget _feeRow(String label, String value) => Row(children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14.5)),
        const Spacer(),
        Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14.5)),
      ]);
}
