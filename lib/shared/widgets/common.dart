import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';

/// Circle avatar with photo, or coloured initials when there is no photo.
class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar({super.key, required this.name, this.photoUrl, this.size = 56});
  final String name;
  final String? photoUrl;
  final double size;

  static const _palette = [
    (Color(0xFFD7F2EE), Color(0xFF0B6B61)),
    (Color(0xFFE2E7FD), Color(0xFF3730A3)),
    (Color(0xFFFDEBD3), Color(0xFF92400E)),
    (Color(0xFFFCE4EC), Color(0xFF9D174D)),
    (Color(0xFFE0F2FE), Color(0xFF075985)),
  ];

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _palette[name.length % _palette.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.32),
      child: Container(
        width: size,
        height: size,
        color: bg,
        alignment: Alignment.center,
        child: photoUrl != null
            ? Image.network(photoUrl!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => _initials(fg))
            : _initials(fg),
      ),
    );
  }

  Widget _initials(Color fg) => Text(
        initials(name),
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: size * 0.34),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.textSecondary, this.background = AppColors.surfaceMuted, this.icon});
  final String text;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
        Text(text, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.3)),
      ]),
    );
  }
}

/// Every demo record must be visibly marked so it is never mistaken for real data.
class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});
  @override
  Widget build(BuildContext context) => const Pill('নমুনা', color: AppColors.warning, background: AppColors.warningSoft);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 12),
      child: Row(children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17))),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.primary, size: 32),
          ),
          const SizedBox(height: 16),
          Text(title, style: t.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[const SizedBox(height: 6), Text(message!, style: t.bodyMedium, textAlign: TextAlign.center)],
          if (action != null) ...[
            const SizedBox(height: 20),
            SizedBox(width: 200, child: OutlinedButton(onPressed: onAction, child: Text(action!))),
          ],
        ]),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.wifi_off_rounded, title: 'লোড করা যায়নি', message: message, action: 'আবার চেষ্টা করুন', onAction: onRetry);
}

/// Placeholder that mirrors the real layout while data loads (feels faster than a spinner).
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({super.key, this.height = 16, this.width = double.infinity, this.radius = 10});
  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE9EDF2),
      highlightColor: const Color(0xFFF7F9FB),
      child: Container(width: width, height: height, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius))),
    );
  }
}

class DoctorCardSkeleton extends StatelessWidget {
  const DoctorCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const ShimmerBox(height: 64, width: 64, radius: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
              ShimmerBox(height: 16, width: 160),
              SizedBox(height: 8),
              ShimmerBox(height: 12, width: 120),
              SizedBox(height: 12),
              ShimmerBox(height: 12, width: 200),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Mandatory notice: this app is not an emergency service.
class EmergencyBanner extends StatelessWidget {
  const EmergencyBanner({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.emergency_outlined, color: AppColors.danger, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'জরুরি অবস্থায় ', style: TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(
                text: 'এই অ্যাপের উপর নির্ভর করবেন না। এখনই ${bnNumber(int.parse(AppConfig.emergencyNumber), grouped: false)}-এ কল করুন বা নিকটস্থ হাসপাতালের জরুরি বিভাগে যান।',
              ),
            ]),
            style: const TextStyle(color: AppColors.danger, fontSize: 13, height: 1.45),
          ),
        ),
      ]),
    );
  }
}

/// Maps the specialty icon key from the API to a Material icon.
IconData specialtyIcon(String? key) => switch (key) {
      'heart' => Icons.favorite_rounded,
      'female' => Icons.pregnant_woman_rounded,
      'baby' => Icons.child_care_rounded,
      'skin' => Icons.face_retouching_natural_rounded,
      'bone' => Icons.accessibility_new_rounded,
      'brain' => Icons.psychology_rounded,
      'ear' => Icons.hearing_rounded,
      'eye' => Icons.visibility_rounded,
      'stomach' => Icons.restaurant_rounded,
      'mind' => Icons.self_improvement_rounded,
      'kidney' => Icons.water_drop_rounded,
      'tooth' => Icons.mood_rounded,
      'lungs' => Icons.air_rounded,
      _ => Icons.medical_services_rounded,
    };

const specialtyTints = [
  Color(0xFFE3F4F1),
  Color(0xFFFDECEF),
  Color(0xFFE7EEFD),
  Color(0xFFFDF3E2),
  Color(0xFFEDE9FE),
  Color(0xFFE0F2FE),
];
const specialtyInks = [
  Color(0xFF0D8478),
  Color(0xFFBE185D),
  Color(0xFF1D4ED8),
  Color(0xFFB45309),
  Color(0xFF6D28D9),
  Color(0xFF0369A1),
];

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? AppColors.danger : AppColors.textPrimary,
    ));
}
