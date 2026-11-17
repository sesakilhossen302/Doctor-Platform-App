import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/common.dart';
import '../doctor_detail_controller.dart';

class DoctorDetailView extends GetView<DoctorDetailController> {
  const DoctorDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final d = controller.doctor.value;
      if (controller.error.value != null) {
        return Scaffold(appBar: AppBar(), body: ErrorState(message: controller.error.value!, onRetry: controller.load));
      }
      if (d == null) return const _DetailSkeleton();
      return Scaffold(
        body: CustomScrollView(slivers: [
          _HeaderSliver(d: d),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            sliver: SliverList.list(children: [
              _Stats(d: d),
              const SizedBox(height: 24),
              _title(context, 'পরামর্শের ধরন বেছে নিন'),
              const SizedBox(height: 10),
              ...d.card.types.map((t) => _TypeOption(type: t, controller: controller)),
              if (d.bio != null && d.bio!.isNotEmpty) ...[
                const SizedBox(height: 18),
                _title(context, 'পরিচিতি'),
                const SizedBox(height: 8),
                Text(d.bio!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6)),
              ],
              if (d.chambers.isNotEmpty) ...[
                const SizedBox(height: 22),
                _title(context, 'চেম্বার'),
                const SizedBox(height: 10),
                ...d.chambers.map((c) => _ChamberCard(chamber: c, schedules: d.schedules.where((s) => s.chamberId == c.id).toList())),
              ],
              if (d.schedules.any((s) => s.type.isOnline)) ...[
                const SizedBox(height: 22),
                _title(context, 'অনলাইন পরামর্শের সময়'),
                const SizedBox(height: 10),
                _ScheduleList(schedules: d.schedules.where((s) => s.type.isOnline).toList()),
              ],
              const SizedBox(height: 22),
              _InfoRow(icon: Icons.translate_rounded, label: 'ভাষা', value: d.languages.map((l) => l == 'Bangla' ? 'বাংলা' : (l == 'English' ? 'ইংরেজি' : l)).join(', ')),
              if (d.bmdcNumber != null) _InfoRow(icon: Icons.badge_outlined, label: 'BMDC রেজি.', value: d.bmdcNumber!),
              if (d.card.isDemo)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
                  child: const Text('এটি একটি নমুনা (ডেমো) প্রোফাইল। প্রকৃত ডাক্তার নন।', style: TextStyle(color: AppColors.warning, fontSize: 13)),
                ),
            ]),
          ),
        ]),
        bottomNavigationBar: _BookBar(controller: controller),
      );
    });
  }

  Widget _title(BuildContext context, String text) => Text(text, style: Theme.of(context).textTheme.titleMedium);
}

class _HeaderSliver extends StatelessWidget {
  const _HeaderSliver({required this.d});
  final DoctorDetail d;

  @override
  Widget build(BuildContext context) {
    final c = d.card;
    final top = MediaQuery.of(context).padding.top;
    return SliverToBoxAdapter(
      child: Container(
        padding: EdgeInsets.fromLTRB(8, top + 4, 20, 26),
        decoration: const BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconButton(onPressed: Get.back, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                child: DoctorAvatar(name: c.nameEn, photoUrl: c.photoUrl, size: 84),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(c.displayName, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700, height: 1.25))),
                    if (c.isVerified) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.verified_rounded, color: Colors.white, size: 20)),
                  ]),
                  if (c.nameBn != null) Text(c.nameEn, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
                  const SizedBox(height: 6),
                  if (c.designationBn != null) Text(c.designationBn!, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                  if (c.degrees != null) Text(c.degrees!, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    ...c.specialtiesBn.map((s) => Pill(s, color: Colors.white, background: Colors.white.withValues(alpha: 0.18))),
                    if (c.isDemo) const DemoBadge(),
                  ]),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.d});
  final DoctorDetail d;

  @override
  Widget build(BuildContext context) {
    final c = d.card;
    Widget stat(IconData icon, String value, String label, Color color) => Expanded(
          child: Column(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          stat(Icons.workspace_premium_outlined, '${bnNumber(c.experienceYears)}+ বছর', 'অভিজ্ঞতা', AppColors.primary),
          stat(Icons.star_rounded, bnNumber(c.ratingAvg), 'রেটিং', AppColors.star),
          stat(Icons.reviews_outlined, bnNumber(c.ratingCount), 'রিভিউ', AppColors.info),
        ]),
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({required this.type, required this.controller});
  final ConsultationType type;
  final DoctorDetailController controller;

  static const _icons = {
    ConsultationType.chamber: Icons.local_hospital_outlined,
    ConsultationType.onlineVideo: Icons.videocam_outlined,
    ConsultationType.onlineAudio: Icons.call_outlined,
  };
  static const _hints = {
    ConsultationType.chamber: 'চেম্বারে সরাসরি দেখা',
    ConsultationType.onlineVideo: 'ঘরে বসে ভিডিও কলে',
    ConsultationType.onlineAudio: 'ফোনের মতো অডিও কলে',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedType.value == type;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => controller.selectedType.value = type,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
            ),
            child: Row(children: [
              Icon(_icons[type], color: selected ? AppColors.primary : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(type.labelBn, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textPrimary)),
                  Text(_hints[type]!, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                ]),
              ),
              Text(taka(controller.feeFor(type)), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
              const SizedBox(width: 8),
              Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? AppColors.primary : AppColors.border),
            ]),
          ),
        ),
      );
    });
  }
}

class _ChamberCard extends StatelessWidget {
  const _ChamberCard({required this.chamber, required this.schedules});
  final ChamberInfo chamber;
  final List<ScheduleBlock> schedules;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.apartment_rounded, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(chamber.hospitalBn ?? chamber.name, style: Theme.of(context).textTheme.titleSmall),
                Text([chamber.address, chamber.districtBn].whereType<String>().join(', '), style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
          if (schedules.isNotEmpty) ...[const SizedBox(height: 12), _ScheduleList(schedules: schedules)],
        ]),
      ),
    );
  }
}

/// Groups days that share the same hours: "শনি–বৃহঃ · বিকাল ৪:০০ – রাত ৮:০০"
class _ScheduleList extends StatelessWidget {
  const _ScheduleList({required this.schedules});
  final List<ScheduleBlock> schedules;

  @override
  Widget build(BuildContext context) {
    final byHours = <String, List<int>>{};
    for (final s in schedules) {
      byHours.putIfAbsent('${s.startTime}-${s.endTime}', () => []).add(s.dayOfWeek);
    }
    return Column(
      children: byHours.entries.map((e) {
        final days = e.value.toSet().toList()..sort((a, b) => ((a + 1) % 7).compareTo((b + 1) % 7)); // Saturday first
        final [start, end] = e.key.split('-');
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.schedule_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(child: Text(days.map((d) => bnWeekdayFromApi[d].replaceAll('বার', '')).join(', '), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
            Text('${bnTimeFromHHmm(start)} – ${bnTimeFromHHmm(end)}', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
          ]),
        );
      }).toList(),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(icon, size: 18, color: AppColors.textMuted),
        const SizedBox(width: 10),
        Text('$label: ', style: Theme.of(context).textTheme.bodyMedium),
        Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14))),
      ]),
    );
  }
}

class _BookBar extends StatelessWidget {
  const _BookBar({required this.controller});
  final DoctorDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(color: AppColors.surface, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))]),
      child: Obx(() {
        final type = controller.selectedType.value;
        return Row(children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('পরামর্শ ফি', style: Theme.of(context).textTheme.bodySmall),
            Text(type == null ? '—' : taka(controller.feeFor(type)), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ]),
          const SizedBox(width: 16),
          Expanded(child: ElevatedButton(onPressed: type == null ? null : controller.book, child: const Text('অ্যাপয়েন্টমেন্ট নিন'))),
        ]);
      }),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(padding: const EdgeInsets.all(20), children: const [
        Row(children: [ShimmerBox(height: 84, width: 84, radius: 26), SizedBox(width: 16), Expanded(child: Column(children: [ShimmerBox(height: 20), SizedBox(height: 10), ShimmerBox(height: 14)]))]),
        SizedBox(height: 24),
        ShimmerBox(height: 100, radius: 18),
        SizedBox(height: 20),
        ShimmerBox(height: 68, radius: 16),
        SizedBox(height: 10),
        ShimmerBox(height: 68, radius: 16),
      ]),
    );
  }
}
