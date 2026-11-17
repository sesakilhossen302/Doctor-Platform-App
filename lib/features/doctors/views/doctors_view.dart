import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/doctor_card.dart';
import '../doctors_controller.dart';

const _sorts = {'rating': 'রেটিং', 'experience': 'অভিজ্ঞতা', 'fee_asc': 'ফি: কম থেকে বেশি', 'fee_desc': 'ফি: বেশি থেকে কম'};

class DoctorsView extends GetView<DoctorsController> {
  const DoctorsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(controller.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: TextField(
            controller: controller.searchCtrl,
            autofocus: controller.focusSearch,
            onChanged: controller.onSearch,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(hintText: 'নাম, বিশেষজ্ঞতা বা ডিগ্রি', prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
        SizedBox(
          height: 42,
          child: Obx(() {
            final f = controller.filter.value;
            return ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), children: [
              _chip('সব', f.type == null, () => controller.setType(null)),
              _chip('চেম্বার', f.type == ConsultationType.chamber, () => controller.setType(ConsultationType.chamber), icon: Icons.local_hospital_outlined),
              _chip('ভিডিও কল', f.type == ConsultationType.onlineVideo, () => controller.setType(ConsultationType.onlineVideo), icon: Icons.videocam_outlined),
              _chip('অডিও কল', f.type == ConsultationType.onlineAudio, () => controller.setType(ConsultationType.onlineAudio), icon: Icons.call_outlined),
              const SizedBox(width: 4),
              _SortChip(current: f.sort, onSelected: controller.setSort),
            ]);
          }),
        ),
        Obx(() => controller.loading.value
            ? const SizedBox(height: 12)
            : Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('${bnNumber(controller.total.value)} জন ডাক্তার পাওয়া গেছে', style: Theme.of(context).textTheme.bodySmall),
                ),
              )),
        Expanded(
          child: Obx(() {
            if (controller.loading.value) {
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                itemCount: 4,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, _) => const DoctorCardSkeleton(),
              );
            }
            if (controller.error.value != null) return ErrorState(message: controller.error.value!, onRetry: controller.refreshList);
            if (controller.doctors.isEmpty) {
              return const EmptyState(icon: Icons.person_search_rounded, title: 'কোনো ডাক্তার পাওয়া যায়নি', message: 'ফিল্টার বদলে বা অন্য এলাকা বেছে আবার চেষ্টা করুন।');
            }
            return RefreshIndicator(
              onRefresh: controller.refreshList,
              child: ListView.separated(
                controller: controller.scroll,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: controller.doctors.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  if (i == controller.doctors.length) {
                    return Obx(() => controller.loadingMore.value
                        ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)))
                        : const SizedBox(height: 8));
                  }
                  return DoctorCardTile(doctor: controller.doctors[i]);
                },
              ),
            );
          }),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        avatar: icon == null ? null : Icon(icon, size: 16, color: selected ? AppColors.primary : AppColors.textSecondary),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        labelStyle: TextStyle(color: selected ? AppColors.primary : AppColors.textPrimary, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({required this.current, required this.onSelected});
  final String current;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.swap_vert_rounded, size: 18, color: AppColors.textSecondary),
      label: Text(_sorts[current] ?? 'সাজান'),
      onPressed: () => showModalBottomSheet(
        context: context,
        builder: (_) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4))),
            const Padding(padding: EdgeInsets.all(16), child: Text('সাজান', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            ..._sorts.entries.map((e) => ListTile(
                  title: Text(e.value),
                  trailing: e.key == current ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
                  onTap: () {
                    Get.back();
                    onSelected(e.key);
                  },
                )),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }
}
