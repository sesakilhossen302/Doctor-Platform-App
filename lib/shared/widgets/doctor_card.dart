import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/models.dart';
import 'common.dart';

class DoctorCardTile extends StatelessWidget {
  const DoctorCardTile({super.key, required this.doctor});
  final DoctorCard doctor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = doctor;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(AppRoutes.doctorDetail, arguments: d.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(clipBehavior: Clip.none, children: [
                DoctorAvatar(name: d.nameEn, photoUrl: d.photoUrl, size: 64),
                if (d.isAvailableNow)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                    ),
                  ),
              ]),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(d.displayName, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    if (d.isVerified) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, size: 17, color: AppColors.primary)],
                  ]),
                  const SizedBox(height: 2),
                  Text(
                    [d.designationBn, d.specialtiesBn.isNotEmpty ? d.specialtiesBn.first : null].whereType<String>().join(' · '),
                    style: t.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (d.degrees != null) Text(d.degrees!, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Pill('${bnNumber(d.ratingAvg)} (${bnNumber(d.ratingCount)})', icon: Icons.star_rounded, color: AppColors.star, background: const Color(0xFFFEF6E4)),
                    Pill('${bnNumber(d.experienceYears)} বছর অভিজ্ঞতা'),
                    if (d.isDemo) const DemoBadge(),
                  ]),
                ]),
              ),
            ]),
            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  [d.chamberName, d.districtBn].whereType<String>().join(', ').ifEmpty('শুধু অনলাইন'),
                  style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (d.offersOnline) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.videocam_outlined, size: 18, color: AppColors.primary)),
              const SizedBox(width: 10),
              Text.rich(TextSpan(children: [
                TextSpan(text: 'ফি ', style: t.bodySmall),
                TextSpan(text: taka(d.lowestFee), style: t.titleSmall?.copyWith(color: AppColors.textPrimary)),
              ])),
            ]),
          ]),
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
