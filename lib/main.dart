import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'core/network/api_client.dart';
import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/services/push_service.dart';
import 'core/services/realtime_service.dart';
import 'core/services/session_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/repositories.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  // App-wide singletons (order matters: storage → api → realtime → session).
  await Get.putAsync(() => StorageService().init());
  Get.put(ApiClient(), permanent: true);
  Get.put(RealtimeService(), permanent: true);
  await Get.putAsync(() => SessionService().init());
  Get.put(CatalogRepository(), permanent: true);
  // Push is optional and configured from the admin dashboard; don't block startup on it.
  Get.put(PushService(), permanent: true).init();

  runApp(const DoctorApp());
}

class DoctorApp extends StatelessWidget {
  const DoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ডাক্তার অ্যাপয়েন্টমেন্ট',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 260),
      // Keep text readable even with very large system font settings.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.3)),
          child: child!,
        );
      },
    );
  }
}
