import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/session_service.dart';
import '../../../core/theme/app_colors.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      final s = Get.find<SessionService>();
      Get.offAllNamed(!s.isLoggedIn ? AppRoutes.login : (s.isDoctor ? AppRoutes.doctorHome : AppRoutes.shell));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        width: double.infinity,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.7, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: Opacity(opacity: v.clamp(0, 1), child: child)),
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(28)),
              child: const Icon(Icons.health_and_safety_rounded, color: Colors.white, size: 50),
            ),
          ),
          const SizedBox(height: 24),
          const Text('ডাক্তার দেখান', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('বিশ্বস্ত ডাক্তার · সহজ অ্যাপয়েন্টমেন্ট', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 15)),
        ]),
      ),
    );
  }
}
