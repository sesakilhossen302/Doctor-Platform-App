import 'package:get/get.dart';

import '../../features/appointments/booking_controller.dart';
import '../../features/appointments/views/booking_success_view.dart';
import '../../features/appointments/views/checkout_view.dart';
import '../../features/appointments/views/patient_details_view.dart';
import '../../features/appointments/views/select_slot_view.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/otp_view.dart';
import '../../features/auth/views/splash_view.dart';
import '../../features/calls/call_controller.dart';
import '../../features/calls/call_view.dart';
import '../../features/calls/incoming_call_view.dart';
import '../../features/doctor/doctor_home_view.dart';
import '../../features/instant_call/instant_call_view.dart';
import '../../features/doctors/doctor_detail_controller.dart';
import '../../features/doctors/doctors_controller.dart';
import '../../features/doctors/views/doctor_detail_view.dart';
import '../../features/doctors/views/doctors_view.dart';
import '../../features/home/shell_view.dart';
import '../../features/locations/location_view.dart';
import '../../features/specialties/specialties_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage>[
    GetPage(name: AppRoutes.splash, page: () => const SplashView()),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => AuthController());
      }),
    ),
    GetPage(name: AppRoutes.otp, page: () => const OtpView()),
    GetPage(name: AppRoutes.shell, page: () => const ShellView(), binding: ShellBinding()),
    GetPage(name: AppRoutes.location, page: () => const LocationView(), transition: Transition.downToUp),
    GetPage(name: AppRoutes.specialties, page: () => const SpecialtiesView()),
    GetPage(
      name: AppRoutes.doctors,
      page: () => const DoctorsView(),
      binding: BindingsBuilder(() {
        Get.put(DoctorsController());
      }),
    ),
    GetPage(
      name: AppRoutes.doctorDetail,
      page: () => const DoctorDetailView(),
      binding: BindingsBuilder(() {
        Get.put(DoctorDetailController());
      }),
    ),
    // The booking flow shares one controller across its four screens.
    GetPage(
      name: AppRoutes.selectSlot,
      page: () => const SelectSlotView(),
      binding: BindingsBuilder(() {
        Get.put(BookingController());
      }),
    ),
    GetPage(name: AppRoutes.patientDetails, page: () => const PatientDetailsView()),
    GetPage(name: AppRoutes.checkout, page: () => const CheckoutView()),
    GetPage(name: AppRoutes.bookingSuccess, page: () => const BookingSuccessView()),
    GetPage(
      name: AppRoutes.instantCall,
      page: () => const InstantCallView(),
      binding: BindingsBuilder(() {
        Get.put(InstantCallController());
      }),
    ),
    // Calls: one CallController per call screen, disposed when the screen closes.
    GetPage(
      name: AppRoutes.call,
      page: () => const CallView(),
      transition: Transition.fadeIn,
      binding: BindingsBuilder(() {
        Get.put(CallController(Get.arguments as CallArgs));
      }),
    ),
    GetPage(name: AppRoutes.incomingCall, page: () => const IncomingCallView(), transition: Transition.downToUp),
    GetPage(
      name: AppRoutes.doctorHome,
      page: () => const DoctorHomeView(),
      binding: BindingsBuilder(() {
        Get.put(DoctorHomeController());
      }),
    ),
  ];
}
