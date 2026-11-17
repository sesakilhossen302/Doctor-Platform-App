import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

class DoctorDetailController extends GetxController {
  final _repo = DoctorRepository();
  late final String doctorId;

  final doctor = Rxn<DoctorDetail>();
  final error = RxnString();
  final selectedType = Rxn<ConsultationType>();

  @override
  void onInit() {
    super.onInit();
    doctorId = Get.arguments as String;
    load();
  }

  Future<void> load() async {
    error.value = null;
    try {
      final d = await _repo.detail(doctorId);
      doctor.value = d;
      // Default to chamber if offered, else the first online type.
      selectedType.value ??= d.card.offersChamber ? ConsultationType.chamber : d.card.types.first;
    } on ApiException catch (e) {
      error.value = e.message;
    }
  }

  int feeFor(ConsultationType t) => t == ConsultationType.chamber ? doctor.value!.card.chamberFee : doctor.value!.card.onlineFee;

  void book() {
    final d = doctor.value;
    final type = selectedType.value;
    if (d == null || type == null) return;
    Get.toNamed(AppRoutes.selectSlot, arguments: {'doctor': d.card, 'type': type});
  }
}
