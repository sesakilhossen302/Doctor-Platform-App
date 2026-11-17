import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/services/session_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/common.dart';

/// বাংলাদেশ → বিভাগ → জেলা picker. Selecting a whole division is allowed.
class LocationView extends StatefulWidget {
  const LocationView({super.key});
  @override
  State<LocationView> createState() => _LocationViewState();
}

class _LocationViewState extends State<LocationView> {
  List<DivisionTree>? _tree;
  String? _error;
  DivisionTree? _division;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final tree = await Get.find<CatalogRepository>().locationTree();
      setState(() => _tree = tree);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _choose(Place? district) async {
    await Get.find<SessionService>().setLocation(SelectedLocation(division: _division!, district: district));
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final current = Get.find<SessionService>().location.value;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(_division == null ? Icons.close_rounded : Icons.arrow_back_rounded),
          onPressed: () => _division == null ? Get.back() : setState(() => _division = null),
        ),
        title: Text(_division == null ? 'বিভাগ নির্বাচন করুন' : '${_division!.nameBn} — জেলা'),
      ),
      body: _error != null
          ? ErrorState(message: _error!, onRetry: _load)
          : _tree == null
              ? ListView(padding: const EdgeInsets.all(20), children: List.generate(8, (_) => const Padding(padding: EdgeInsets.only(bottom: 10), child: ShimmerBox(height: 58, radius: 14))))
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                      decoration: const InputDecoration(hintText: 'খুঁজুন…', prefixIcon: Icon(Icons.search_rounded)),
                    ),
                  ),
                  Expanded(child: _division == null ? _divisions(t, current) : _districts(t, current)),
                ]),
    );
  }

  bool _match(Place p) => _query.isEmpty || p.nameBn.contains(_query) || p.nameEn.toLowerCase().contains(_query);

  Widget _divisions(TextTheme t, SelectedLocation? current) {
    final items = _tree!.where(_match).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
      _tile(
        icon: Icons.public_rounded,
        title: 'সারা বাংলাদেশ',
        subtitle: 'সব এলাকার ডাক্তার',
        selected: current == null,
        onTap: () async {
          await Get.find<SessionService>().clearLocation();
          Get.back();
        },
      ),
      ...items.map((d) => _tile(
            icon: Icons.map_outlined,
            title: '${d.nameBn} বিভাগ',
            subtitle: '${d.nameEn} · ${d.districts.length} জেলা',
            selected: current?.division.id == d.id,
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            onTap: () => setState(() {
              _division = d;
              _query = '';
            }),
          )),
    ]);
  }

  Widget _districts(TextTheme t, SelectedLocation? current) {
    final items = _division!.districts.where(_match).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
      _tile(
        icon: Icons.select_all_rounded,
        title: 'পুরো ${_division!.nameBn} বিভাগ',
        selected: current?.division.id == _division!.id && current?.district == null,
        onTap: () => _choose(null),
      ),
      ...items.map((d) => _tile(
            icon: Icons.location_city_rounded,
            title: d.nameBn,
            subtitle: d.nameEn,
            selected: current?.district?.id == d.id,
            onTap: () => _choose(d),
          )),
    ]);
  }

  Widget _tile({required IconData icon, required String title, String? subtitle, required bool selected, Widget? trailing, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? AppColors.primary : AppColors.border),
            ),
            child: Row(children: [
              Icon(icon, color: selected ? AppColors.primary : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: selected ? AppColors.primary : AppColors.textPrimary)),
                  if (subtitle != null) Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                ]),
              ),
              trailing ?? (selected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : const SizedBox.shrink()),
            ]),
          ),
        ),
      ),
    );
  }
}
