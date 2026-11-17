import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/services/session_service.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

class HomeController extends GetxController {
  final _catalog = Get.find<CatalogRepository>();
  final _doctors = DoctorRepository();
  SessionService get session => Get.find();

  final specialties = <Specialty>[].obs;
  final topDoctors = <DoctorCard>[].obs;
  final onlineNow = <DoctorCard>[].obs;
  final loading = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
    // Reload doctors whenever the user changes area.
    ever(session.location, (_) => load());
  }

  DoctorFilter get areaFilter {
    final loc = session.location.value;
    return DoctorFilter(divisionId: loc?.division.id, districtId: loc?.district?.id);
  }

  Future<void> load() async {
    error.value = null;
    loading.value = specialties.isEmpty;
    try {
      // Three independent requests in parallel — the home screen appears as soon as all land.
      final results = await Future.wait([
        _catalog.specialties(),
        _doctors.list(areaFilter, limit: 5),
        _doctors.list(DoctorFilter(availableNow: true, type: ConsultationType.onlineVideo), limit: 8),
      ]);
      specialties.assignAll(results[0] as List<Specialty>);
      topDoctors.assignAll((results[1] as Paged<DoctorCard>).items);
      onlineNow.assignAll((results[2] as Paged<DoctorCard>).items);
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      loading.value = false;
    }
  }
}
