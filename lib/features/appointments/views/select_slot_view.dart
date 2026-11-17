import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/common.dart';
import '../booking_controller.dart';
import 'booking_widgets.dart';

class SelectSlotView extends GetView<BookingController> {
  const SelectSlotView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('সময় নির্বাচন')),
      body: Column(children: [
        const BookingSteps(current: 0),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: BookingDoctorSummary(doctor: controller.doctor, type: controller.type)),
        const SizedBox(height: 18),
        Expanded(
          child: Obx(() {
            if (controller.loadingDates.value) {
              return ListView(padding: const EdgeInsets.all(20), children: const [ShimmerBox(height: 76, radius: 16), SizedBox(height: 20), ShimmerBox(height: 180, radius: 16)]);
            }
            if (controller.error.value != null && controller.dates.isEmpty) {
              return ErrorState(message: controller.error.value!, onRetry: controller.loadDates);
            }
            if (controller.dates.isEmpty) {
              return const EmptyState(icon: Icons.event_busy_rounded, title: 'আগামী ১৪ দিনে কোনো ফাঁকা সময় নেই', message: 'অন্য ডাক্তার বা অন্য পরামর্শের ধরন চেষ্টা করুন।');
            }
            return ListView(padding: EdgeInsets.zero, children: [
              const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Text('তারিখ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
              const SizedBox(height: 10),
              SizedBox(
                height: 84,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.dates.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final d = controller.dates[i];
                    final date = DateTime.parse(d.date);
                    final selected = controller.selectedDate.value == d.date;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => controller.selectDate(d.date),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 66,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primary : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(bnDayShort(date), style: TextStyle(fontSize: 12.5, color: selected ? Colors.white70 : AppColors.textMuted)),
                          Text(bnNumber(date.day), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: selected ? Colors.white : AppColors.textPrimary)),
                          Text('${bnNumber(d.freeSlots)} ফাঁকা', style: TextStyle(fontSize: 11, color: selected ? Colors.white70 : AppColors.success)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              if (controller.loadingSlots.value)
                const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)))
              else if (controller.onLeave.value)
                const EmptyState(icon: Icons.beach_access_rounded, title: 'এই দিন ডাক্তার ছুটিতে আছেন')
              else
                ...controller.groupedSlots.entries.map((g) => Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(g.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: g.value.map((s) {
                            final selected = controller.selectedSlot.value?.startAt == s.startAt;
                            return SizedBox(
                              width: (MediaQuery.of(context).size.width - 40 - 16) / 3,
                              child: Material(
                                color: !s.available ? AppColors.surfaceMuted : (selected ? AppColors.primary : AppColors.surface),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: s.available ? () => controller.selectedSlot.value = s : null,
                                  child: Container(
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                                    ),
                                    child: Text(
                                      bnTimeFromHHmm(s.time).split(' ').last,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: !s.available ? AppColors.textMuted : (selected ? Colors.white : AppColors.textPrimary),
                                        decoration: s.available ? null : TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ]),
                    )),
            ]);
          }),
        ),
      ]),
      bottomNavigationBar: Obx(() => BottomAction(
            top: controller.selectedSlot.value == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      const Icon(Icons.event_available_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(child: Text(controller.slotLabel, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                    ]),
                  ),
            child: ElevatedButton(onPressed: controller.selectedSlot.value == null ? null : controller.toPatientDetails, child: const Text('পরবর্তী')),
          )),
    );
  }
}
