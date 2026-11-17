import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../auth_controller.dart';

class OtpView extends GetView<AuthController> {
  const OtpView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
          Text('কোড যাচাই করুন', style: t.headlineMedium),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(style: t.bodyLarge?.copyWith(color: AppColors.textSecondary, height: 1.5), children: [
              const TextSpan(text: 'আমরা একটি ৬ সংখ্যার কোড পাঠিয়েছি '),
              TextSpan(text: controller.destination, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              TextSpan(text: controller.method.value == LoginMethod.email ? ' ঠিকানায়। ইনবক্স বা স্প্যাম ফোল্ডার দেখুন।' : ' নম্বরে।'),
            ]),
          ),
          const SizedBox(height: 32),
          _OtpBoxes(controller: controller),
          Obx(() => controller.devCode.value == null
              ? const SizedBox.shrink()
              : Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
                  child: Text('ডেমো মোড: কোড ${controller.devCode.value}', style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600)),
                )),
          Obx(() => controller.error.value == null
              ? const SizedBox(height: 24)
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(controller.error.value!, style: const TextStyle(color: AppColors.danger)),
                )),
          Obx(() => ElevatedButton(
                onPressed: controller.loading.value ? null : controller.verify,
                child: controller.loading.value
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('যাচাই করুন'),
              )),
          const SizedBox(height: 16),
          Center(
            child: Obx(() => controller.resendIn.value > 0
                ? Text('${bnNumber(controller.resendIn.value)} সেকেন্ড পর আবার কোড পাঠানো যাবে', style: t.bodyMedium)
                : TextButton(onPressed: () => controller.requestOtp(resend: true), child: const Text('আবার কোড পাঠান'))),
          ),
        ]),
      ),
    );
  }
}

/// Six visual boxes backed by one hidden TextField (works with SMS autofill & paste).
class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({required this.controller});
  final AuthController controller;
  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.otpCtrl.addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _onChange() {
    setState(() {});
    if (widget.controller.otpCtrl.text.length == 6) widget.controller.verify();
  }

  @override
  void dispose() {
    widget.controller.otpCtrl.removeListener(_onChange);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.otpCtrl.text;
    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: Stack(children: [
        Opacity(
          opacity: 0,
          child: TextField(
            controller: widget.controller.otpCtrl,
            focusNode: _focus,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (i) {
            final filled = i < code.length;
            final active = i == code.length && _focus.hasFocus;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 48,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: filled ? AppColors.primarySoft : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: active ? AppColors.primary : (filled ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border), width: active ? 1.8 : 1),
              ),
              child: Text(filled ? code[i] : '', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            );
          }),
        ),
      ]),
    );
  }
}
