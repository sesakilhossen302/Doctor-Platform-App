import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/call_models.dart';

const _bkashPink = Color(0xFFE2136E);

/// bKash-style checkout sheet. The money movement and verification happen on the server
/// (`pay` calls the API); this sheet never decides that a payment succeeded by itself.
Future<PaymentResult?> showPaymentSheet({
  required int amount,
  required String purpose,
  required String reference,
  required Future<PaymentResult> Function() pay,
}) {
  return Get.bottomSheet<PaymentResult>(
    _PaymentSheet(amount: amount, purpose: purpose, reference: reference, pay: pay),
    // Get.bottomSheet does not pick up the theme's sheet colour, so set it explicitly.
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
  );
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.amount, required this.purpose, required this.reference, required this.pay});
  final int amount;
  final String purpose;
  final String reference;
  final Future<PaymentResult> Function() pay;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  bool _paying = false;
  PaymentResult? _done;
  String? _error;

  Future<void> _pay() async {
    setState(() {
      _paying = true;
      _error = null;
    });
    try {
      final r = await widget.pay();
      setState(() => _done = r);
      await Future.delayed(const Duration(milliseconds: 1300));
      Get.back(result: r);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 18),
            if (_done != null) _success() else _checkout(context),
          ]),
        ),
      ),
    );
  }

  Widget _checkout(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: _bkashPink, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: const Text('b', style: TextStyle(color: _bkashPink, fontSize: 28, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('বিকাশ পেমেন্ট', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
              Text(widget.purpose, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      Row(children: [
        const Text('রেফারেন্স', style: TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Text(widget.reference, style: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.5)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        const Text('পরিশোধযোগ্য', style: TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Text(taka(widget.amount), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      ]),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
        child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.science_outlined, color: AppColors.warning, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text('ডেমো মোড: কোনো আসল টাকা কাটা হবে না। লাইভ বিকাশ অ্যাকাউন্ট যুক্ত হলে এখানে বিকাশের পেজ খুলবে।',
                style: TextStyle(color: AppColors.warning, fontSize: 12.5, height: 1.45)),
          ),
        ]),
      ),
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: AppColors.danger)),
      ],
      const SizedBox(height: 18),
      ElevatedButton(
        onPressed: _paying ? null : _pay,
        style: ElevatedButton.styleFrom(backgroundColor: _bkashPink),
        child: _paying
            ? const Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
                SizedBox(width: 12),
                Text('যাচাই হচ্ছে…'),
              ])
            : Text('${taka(widget.amount)} পরিশোধ করুন'),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: _paying ? null : () => Get.back(), child: const Text('পরে করব', style: TextStyle(color: AppColors.textSecondary))),
    ]);
  }

  Widget _success() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(color: AppColors.successSoft, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: AppColors.success, size: 48),
          ),
        ),
        const SizedBox(height: 16),
        const Text('পেমেন্ট সফল হয়েছে', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('ট্রানজেকশন: ${_done!.trxId ?? _done!.code}', style: const TextStyle(color: AppColors.textSecondary)),
      ]),
    );
  }
}
