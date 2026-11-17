import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/session_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/common.dart';

class SpecialtiesView extends StatefulWidget {
  const SpecialtiesView({super.key});
  @override
  State<SpecialtiesView> createState() => _SpecialtiesViewState();
}

class _SpecialtiesViewState extends State<SpecialtiesView> {
  List<Specialty>? _items;
  String? _error;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final s = await Get.find<CatalogRepository>().specialties();
      setState(() => _items = s);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = (_items ?? []).where((s) => _q.isEmpty || s.nameBn.contains(_q) || s.nameEn.toLowerCase().contains(_q.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('বিশেষজ্ঞ বিভাগ')),
      body: _error != null
          ? ErrorState(message: _error!, onRetry: _load)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v.trim()),
                  decoration: const InputDecoration(hintText: 'যেমন: হৃদরোগ, শিশু, Skin…', prefixIcon: Icon(Icons.search_rounded)),
                ),
              ),
              Expanded(
                child: _items == null
                    ? GridView.count(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.45,
                        children: List.generate(8, (_) => const ShimmerBox(height: 100, radius: 18)),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: list.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 128),
                        itemBuilder: (_, i) {
                          final s = list[i];
                          final idx = _items!.indexOf(s);
                          final tint = specialtyTints[idx % specialtyTints.length];
                          final ink = specialtyInks[idx % specialtyInks.length];
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                final loc = Get.find<SessionService>().location.value;
                                Get.toNamed(
                                  AppRoutes.doctors,
                                  arguments: DoctorFilter(divisionId: loc?.division.id, districtId: loc?.district?.id, specialtyId: s.id),
                                  parameters: {'title': s.nameBn},
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(14)),
                                    child: Icon(specialtyIcon(s.icon), color: ink, size: 24),
                                  ),
                                  const Spacer(),
                                  Text(s.nameBn, style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text('${s.nameEn} · ${bnNumber(s.doctorCount)} জন', style: const TextStyle(fontSize: 12, color: AppColors.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ]),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ]),
    );
  }
}
