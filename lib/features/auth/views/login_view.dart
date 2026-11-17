import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../auth_controller.dart';

/// "মোবাইল | ইমেইল" segmented switch.
class _MethodSwitch extends StatelessWidget {
  const _MethodSwitch({required this.controller});
  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final m = controller.method.value;
      Widget seg(LoginMethod value, IconData icon, String label) {
        final on = m == value;
        return Expanded(
          child: GestureDetector(
            onTap: () => controller.switchMethod(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? AppColors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: on ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))] : null,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 18, color: on ? AppColors.primary : AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: on ? AppColors.primary : AppColors.textSecondary)),
              ]),
            ),
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          seg(LoginMethod.email, Icons.mail_outline_rounded, 'ইমেইল'),
          seg(LoginMethod.phone, Icons.phone_iphone_rounded, 'মোবাইল'),
        ]),
      );
    });
  }
}

class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 24), children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.health_and_safety_rounded, color: AppColors.primary, size: 34),
            ),
          ),
          const SizedBox(height: 28),
          Text('স্বাগতম 👋', style: t.headlineMedium),
          const SizedBox(height: 8),
          Obx(() => Text(
                controller.method.value == LoginMethod.email
                    ? 'আপনার ইমেইল দিন। আমরা ইমেইলে একটি ৬ সংখ্যার কোড পাঠাব।'
                    : 'আপনার মোবাইল নম্বর দিন। আমরা একটি ৬ সংখ্যার কোড পাঠাব।',
                style: t.bodyLarge?.copyWith(color: AppColors.textSecondary, height: 1.5),
              )),
          const SizedBox(height: 24),
          _MethodSwitch(controller: controller),
          const SizedBox(height: 20),
          Obx(() {
            if (controller.method.value == LoginMethod.email) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ইমেইল', style: t.titleSmall),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('email'),
                  controller: controller.emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  style: t.titleMedium,
                  onChanged: (_) => controller.error.value = null,
                  onSubmitted: (_) => controller.requestOtp(),
                  decoration: const InputDecoration(hintText: 'you@gmail.com', prefixIcon: Icon(Icons.alternate_email_rounded)),
                ),
              ]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('মোবাইল নম্বর', style: t.titleSmall),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('phone'),
                controller: controller.phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: t.titleMedium?.copyWith(letterSpacing: 1.2),
                onChanged: (_) => controller.error.value = null,
                onSubmitted: (_) => controller.requestOtp(),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '01XXXXXXXXX',
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(left: 12, right: 8),
                    padding: const EdgeInsets.only(right: 10),
                    decoration: const BoxDecoration(border: Border(right: BorderSide(color: AppColors.border))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Text('🇧🇩', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 6),
                      Text('+880', style: t.titleSmall?.copyWith(color: AppColors.textSecondary)),
                    ]),
                  ),
                ),
              ),
            ]);
          }),
          const SizedBox(height: 16),
          Obx(() => InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => controller.consent.toggle(),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: Checkbox(value: controller.consent.value, onChanged: (v) => controller.consent.value = v ?? false),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text.rich(
                        TextSpan(style: t.bodyMedium?.copyWith(height: 1.5), children: [
                          const TextSpan(text: 'আমি '),
                          TextSpan(text: 'শর্তাবলী', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600), recognizer: TapGestureRecognizer()..onTap = () {}),
                          const TextSpan(text: ' ও '),
                          TextSpan(text: 'গোপনীয়তা নীতি', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600), recognizer: TapGestureRecognizer()..onTap = () {}),
                          const TextSpan(text: ' পড়েছি এবং আমার তথ্য ব্যবহারে সম্মতি দিচ্ছি।'),
                        ]),
                      ),
                    ),
                  ),
                ]),
              )),
          Obx(() => controller.error.value == null
              ? const SizedBox(height: 24)
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(controller.error.value!, style: const TextStyle(color: AppColors.danger, fontSize: 13.5)),
                )),
          Obx(() => ElevatedButton(
                onPressed: controller.loading.value ? null : () => controller.requestOtp(),
                child: controller.loading.value
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('কোড পাঠান'),
              )),
          const SizedBox(height: 40),
          Row(children: [
            const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Expanded(child: Text('আপনার তথ্য এনক্রিপ্ট করে নিরাপদে রাখা হয়।', style: t.bodySmall)),
          ]),
        ]),
      ),
    );
  }
}
