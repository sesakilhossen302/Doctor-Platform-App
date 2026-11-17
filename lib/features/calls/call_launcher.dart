import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../data/repositories/call_repositories.dart';
import '../../shared/widgets/common.dart';
import 'call_controller.dart';

/// Patient taps "call the doctor" on a paid online appointment.
Future<void> startAppointmentCall(
  BuildContext context, {
  required String appointmentId,
  required String doctorName,
  String? doctorNameEn,
  String? doctorPhoto,
  String? subtitle,
}) async {
  try {
    final c = await CallRepository().startForAppointment(appointmentId);
    await Get.toNamed(
      AppRoutes.call,
      arguments: CallArgs(
        channel: c.channelName,
        media: c.media,
        peerName: doctorName,
        peerSubtitle: subtitle,
        peerPhoto: doctorPhoto,
        peerAvatarName: doctorNameEn ?? c.doctorName,
        consultationId: c.id,
        waitingText: 'ডাক্তারকে কল করা হচ্ছে…\nডাক্তার কল ধরলেই কথা বলতে পারবেন।',
      ),
    );
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message, error: true);
  }
}
