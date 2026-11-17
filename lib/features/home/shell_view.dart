import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../appointments/my_appointments_view.dart';
import '../profile/profile_view.dart';
import 'home_controller.dart';
import 'home_view.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(HomeController());
    Get.put(MyAppointmentsController());
  }
}

class ShellController extends GetxController {
  final index = 0.obs;
}

class ShellView extends StatelessWidget {
  const ShellView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(ShellController());
    return Obx(() => Scaffold(
          body: IndexedStack(index: c.index.value, children: const [HomeView(), MyAppointmentsView(), ProfileView()]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: c.index.value,
            onDestinationSelected: (i) {
              c.index.value = i;
              if (i == 1) Get.find<MyAppointmentsController>().refreshAll();
            },
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'হোম'),
              NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'অ্যাপয়েন্টমেন্ট'),
              NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'প্রোফাইল'),
            ],
          ),
        ));
  }
}
