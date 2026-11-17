import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../booking_controller.dart';
import 'booking_widgets.dart';

class PatientDetailsView extends GetView<BookingController> {
  const PatientDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('রোগীর তথ্য')),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const BookingSteps(current: 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Obx(() => Row(children: [
                  _toggle('নিজের জন্য', controller.forSelf.value, () => controller.forSelf.value = true),
                  const SizedBox(width: 10),
                  _toggle('অন্য কারো জন্য', !controller.forSelf.value, () {
                    controller.forSelf.value = false;
                    controller.nameCtrl.clear();
                  }),
                ])),
            const SizedBox(height: 22),
            Text('রোগীর পুরো নাম *', style: t.titleSmall),
            const SizedBox(height: 8),
            TextField(controller: controller.nameCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'যেমন: রহিম উদ্দিন')),
            const SizedBox(height: 18),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 2,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('বয়স', style: t.titleSmall),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller.ageCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(hintText: 'বছর', counterText: ''),
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('লিঙ্গ', style: t.titleSmall),
                  const SizedBox(height: 8),
                  Obx(() => Row(children: [
                        for (final g in const [('MALE', 'পুরুষ'), ('FEMALE', 'নারী')]) ...[
                          Expanded(child: _toggle(g.$2, controller.gender.value == g.$1, () => controller.gender.value = g.$1, compact: true)),
                          if (g.$1 == 'MALE') const SizedBox(width: 8),
                        ],
                      ])),
                ]),
              ),
            ]),
            const SizedBox(height: 18),
            Text('সমস্যার সংক্ষিপ্ত বিবরণ', style: t.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: controller.reasonCtrl,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(hintText: 'যেমন: ৩ দিন ধরে জ্বর ও মাথাব্যথা'),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.infoSoft, borderRadius: BorderRadius.circular(12)),
              child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.shield_outlined, color: AppColors.info, size: 18),
                SizedBox(width: 8),
                Expanded(child: Text('শুধু প্রয়োজনীয় তথ্য নেওয়া হয়। আপনার তথ্য শুধু সংশ্লিষ্ট ডাক্তার ও অনুমোদিত কর্মী দেখতে পারবেন।', style: TextStyle(color: AppColors.info, fontSize: 12.5, height: 1.45))),
              ]),
            ),
          ]),
        ),
      ]),
      bottomNavigationBar: BottomAction(
        child: ElevatedButton(
          onPressed: () {
            final err = controller.validatePatient();
            if (err != null) {
              showSnack(context, err, error: true);
              return;
            }
            FocusScope.of(context).unfocus();
            controller.toCheckout();
          },
          child: const Text('পরবর্তী'),
        ),
      ),
    );
  }

  Widget _toggle(String label, bool selected, VoidCallback onTap, {bool compact = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: compact ? 54 : 46,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.textSecondary)),
      ),
    );
  }
}
