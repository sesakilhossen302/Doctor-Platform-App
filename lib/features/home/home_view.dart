import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/doctor_card.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.load,
      color: AppColors.primary,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: _Header(controller: controller)),
        SliverToBoxAdapter(
          child: Obx(() {
            if (controller.error.value != null && controller.specialties.isEmpty) {
              return Padding(padding: const EdgeInsets.only(top: 40), child: ErrorState(message: controller.error.value!, onRetry: controller.load));
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _InstantCallCard(),
              SectionHeader('বিশেষজ্ঞ বিভাগ', action: 'সব দেখুন', onAction: () => Get.toNamed(AppRoutes.specialties)),
              _SpecialtyGrid(controller: controller),
              if (controller.loading.value || controller.onlineNow.isNotEmpty) ...[
                SectionHeader('এখন অনলাইনে আছেন',
                    action: 'সব', onAction: () => Get.toNamed(AppRoutes.doctors, arguments: DoctorFilter(availableNow: true, type: ConsultationType.onlineVideo))),
                _OnlineNowStrip(controller: controller),
              ],
              SectionHeader(
                controller.session.location.value == null ? 'জনপ্রিয় ডাক্তার' : 'আপনার এলাকার ডাক্তার',
                action: 'সব দেখুন',
                onAction: () => Get.toNamed(AppRoutes.doctors, arguments: controller.areaFilter),
              ),
              if (controller.loading.value)
                ...List.generate(3, (_) => const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 12), child: DoctorCardSkeleton()))
              else if (controller.topDoctors.isEmpty)
                const EmptyState(icon: Icons.person_search_rounded, title: 'এই এলাকায় এখনো ডাক্তার নেই', message: 'অন্য এলাকা বেছে নিন বা অনলাইন পরামর্শ নিন।')
              else
                ...controller.topDoctors.map((d) => Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: DoctorCardTile(doctor: d))),
              const SizedBox(height: 8),
              const EmergencyBanner(),
              const SizedBox(height: 28),
            ]);
          }),
        ),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: InkWell(
              onTap: () => Get.toNamed(AppRoutes.location),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('আপনার এলাকা', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5)),
                  Row(children: [
                    const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Obx(() => Text(
                            controller.session.location.value?.labelBn ?? 'সারা বাংলাদেশ',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          )),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
                  ]),
                ]),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
            child: IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded, color: Colors.white)),
          ),
        ]),
        const SizedBox(height: 20),
        Obx(() => Text(
              controller.session.userName.value == null ? 'আজ কেমন আছেন?' : 'হ্যালো, ${controller.session.userName.value!.split(' ').first}',
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
            )),
        Text('সঠিক ডাক্তার খুঁজুন, ঘরে বসেই অ্যাপয়েন্টমেন্ট নিন', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14)),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () => Get.toNamed(AppRoutes.doctors, arguments: controller.areaFilter.copyWith(q: ''), parameters: {'search': '1'}),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 6)),
            ]),
            child: const Row(children: [
              Icon(Icons.search_rounded, color: AppColors.textMuted),
              SizedBox(width: 10),
              Expanded(child: Text('ডাক্তার, বিশেষজ্ঞতা বা হাসপাতাল খুঁজুন', style: TextStyle(color: AppColors.textMuted, fontSize: 14.5))),
              Icon(Icons.tune_rounded, color: AppColors.primary),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Entry to the call center: pay a small fee, talk to an agent, get transferred to a doctor.
class _InstantCallCard extends StatelessWidget {
  const _InstantCallCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Get.toNamed(AppRoutes.instantCall),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
            child: Row(children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.headset_mic_rounded, color: AppColors.success, size: 28),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('এখনই কথা বলুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  SizedBox(height: 2),
                  Text('কল সেন্টার আপনাকে সঠিক ডাক্তারের সাথে যুক্ত করবে', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.call_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text('কল', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SpecialtyGrid extends StatelessWidget {
  const _SpecialtyGrid({required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.loading.value && controller.specialties.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Wrap(spacing: 12, runSpacing: 12, children: List.generate(8, (_) => const ShimmerBox(height: 92, width: 76, radius: 18))),
      );
    }
    final items = controller.specialties.take(8).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: 104),
        itemBuilder: (_, i) => SpecialtyTile(specialty: items[i], index: i),
      ),
    );
  }
}

class SpecialtyTile extends StatelessWidget {
  const SpecialtyTile({super.key, required this.specialty, required this.index});
  final Specialty specialty;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tint = specialtyTints[index % specialtyTints.length];
    final ink = specialtyInks[index % specialtyInks.length];
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Get.toNamed(
        AppRoutes.doctors,
        arguments: Get.find<HomeController>().areaFilter.copyWith(specialtyId: specialty.id),
        parameters: {'title': specialty.nameBn},
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(18)),
            child: Icon(specialtyIcon(specialty.icon), color: ink, size: 28),
          ),
          const SizedBox(height: 7),
          Text(specialty.nameBn, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, height: 1.2, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
        ]),
      ),
    );
  }
}

class _OnlineNowStrip extends StatelessWidget {
  const _OnlineNowStrip({required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 184,
      child: controller.loading.value
          ? ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => const ShimmerBox(width: 150, height: 184, radius: 20),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: controller.onlineNow.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final d = controller.onlineNow[i];
                return SizedBox(
                  width: 150,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Get.toNamed(AppRoutes.doctorDetail, arguments: d.id),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Stack(clipBehavior: Clip.none, children: [
                            DoctorAvatar(name: d.nameEn, photoUrl: d.photoUrl, size: 52),
                            Positioned(
                              right: -3,
                              bottom: -3,
                              child: Container(
                                width: 15,
                                height: 15,
                                decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          Text(d.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                          Text(d.specialtiesBn.isEmpty ? '' : d.specialtiesBn.first, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.primary, fontSize: 12.5)),
                          const Spacer(),
                          Row(children: [
                            const Icon(Icons.videocam_rounded, size: 16, color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text(taka(d.onlineFee), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
