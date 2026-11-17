import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/session_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/common.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  SessionService get _session => Get.find();

  Future<void> _editName(BuildContext context) async {
    final ctrl = TextEditingController(text: _session.userName.value ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('আপনার নাম'),
        content: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'পুরো নাম')),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('বাতিল')),
          TextButton(onPressed: () => Get.back(result: ctrl.text.trim()), child: const Text('সংরক্ষণ')),
        ],
      ),
    );
    if (name == null || name.length < 2) return;
    try {
      await ProfileRepository().update({'name': name});
      await _session.setName(name);
      if (context.mounted) showSnack(context, 'নাম সংরক্ষিত হয়েছে');
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('লগ আউট করবেন?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('না')),
          TextButton(onPressed: () => Get.back(result: true), style: TextButton.styleFrom(foregroundColor: AppColors.danger), child: const Text('লগ আউট')),
        ],
      ),
    );
    if (ok != true) return;
    await _session.logout();
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('প্রোফাইল')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Obx(() => Row(children: [
                  DoctorAvatar(name: _session.userName.value ?? 'User', size: 60),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_session.userName.value ?? 'নাম যোগ করুন', style: t.titleMedium),
                      const SizedBox(height: 2),
                      Text(_session.userPhone.value == null ? '' : '+88 ${_session.userPhone.value}', style: t.bodyMedium),
                    ]),
                  ),
                  IconButton(onPressed: () => _editName(context), icon: const Icon(Icons.edit_outlined, color: AppColors.primary)),
                ])),
          ),
        ),
        const SizedBox(height: 20),
        _Group(items: [
          _Item(Icons.location_on_outlined, 'আমার এলাকা', trailing: Obx(() => Text(_session.location.value?.labelBn ?? 'সারা দেশ', style: t.bodySmall)), onTap: () => Get.toNamed(AppRoutes.location)),
          _Item(Icons.medical_services_outlined, 'বিশেষজ্ঞ বিভাগ', onTap: () => Get.toNamed(AppRoutes.specialties)),
        ]),
        const SizedBox(height: 14),
        _Group(items: [
          _Item(Icons.help_outline_rounded, 'সাহায্য ও প্রশ্নোত্তর', onTap: () => _info(context, 'সাহায্য', 'যেকোনো সমস্যায় আমাদের সাপোর্ট টিমের সাথে যোগাযোগ করুন। (সাপোর্ট নম্বর ক্লায়েন্ট নির্ধারণ করবেন)')),
          _Item(Icons.privacy_tip_outlined, 'গোপনীয়তা নীতি', onTap: () => _info(context, 'গোপনীয়তা নীতি', 'আপনার ব্যক্তিগত ও স্বাস্থ্য তথ্য এনক্রিপ্ট করে রাখা হয় এবং শুধু অনুমোদিত ব্যক্তিরা দেখতে পারেন। পূর্ণ নীতি আইনি পর্যালোচনার পর প্রকাশ করা হবে।')),
          _Item(Icons.description_outlined, 'শর্তাবলী', onTap: () => _info(context, 'শর্তাবলী', 'এই অ্যাপ জরুরি চিকিৎসা সেবার বিকল্প নয়। পূর্ণ শর্তাবলী ক্লায়েন্টের অনুমোদনের পর প্রকাশ করা হবে।')),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            const Icon(Icons.emergency_rounded, color: AppColors.danger),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('জরুরি সেবা', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
                Text(
                  'জাতীয় জরুরি সেবা: ${bnNumber(int.parse(AppConfig.emergencyNumber), grouped: false)} · স্বাস্থ্য বাতায়ন: ${bnNumber(int.parse(AppConfig.healthHotline), grouped: false)}',
                  style: const TextStyle(color: AppColors.danger, fontSize: 13),
                ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        _Group(items: [_Item(Icons.logout_rounded, 'লগ আউট', danger: true, onTap: () => _logout(context))]),
        const SizedBox(height: 20),
        Center(child: Text('ভার্সন ০.১.০ · ডেমো', style: t.bodySmall)),
      ]),
    );
  }

  void _info(BuildContext context, String title, String body) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(body, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6, color: AppColors.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

class _Item {
  _Item(this.icon, this.label, {this.trailing, this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
}

class _Group extends StatelessWidget {
  const _Group({required this.items});
  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            ListTile(
              leading: Icon(items[i].icon, color: items[i].danger ? AppColors.danger : AppColors.textSecondary),
              title: Text(items[i].label, style: TextStyle(fontWeight: FontWeight.w500, color: items[i].danger ? AppColors.danger : AppColors.textPrimary)),
              trailing: items[i].trailing ?? (items[i].danger ? null : const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted)),
              onTap: items[i].onTap,
            ),
          ],
        ],
      ),
    );
  }
}
