import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/common.dart';

/// "১ — ২ — ৩" progress indicator shown at the top of every booking step.
class BookingSteps extends StatelessWidget {
  const BookingSteps({super.key, required this.current});
  final int current;

  static const _labels = ['সময়', 'রোগীর তথ্য', 'নিশ্চিত'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Row(
        children: List.generate(_labels.length * 2 - 1, (i) {
          if (i.isOdd) {
            final done = (i ~/ 2) < current;
            return Expanded(child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 6), color: done ? AppColors.primary : AppColors.border));
          }
          final step = i ~/ 2;
          final active = step <= current;
          return Row(children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: active ? AppColors.primary : AppColors.surfaceMuted, shape: BoxShape.circle),
              child: step < current
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                  : Text(bnNumber(step + 1), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.textMuted)),
            ),
            const SizedBox(width: 6),
            Text(_labels[step], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: active ? AppColors.textPrimary : AppColors.textMuted)),
          ]);
        }),
      ),
    );
  }
}

/// Compact doctor summary used across booking screens.
class BookingDoctorSummary extends StatelessWidget {
  const BookingDoctorSummary({super.key, required this.doctor, required this.type, this.subtitle});
  final DoctorCard doctor;
  final ConsultationType type;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          DoctorAvatar(name: doctor.nameEn, photoUrl: doctor.photoUrl, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(doctor.displayName, style: Theme.of(context).textTheme.titleSmall),
              Text(doctor.specialtiesBn.isEmpty ? '' : doctor.specialtiesBn.first, style: const TextStyle(color: AppColors.primary, fontSize: 13)),
              if (subtitle != null) Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          Pill(type.labelBn, color: AppColors.primary, background: AppColors.primarySoft),
        ]),
      ),
    );
  }
}

class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child, this.top});
  final Widget child;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(color: AppColors.surface, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [?top, child]),
    );
  }
}
