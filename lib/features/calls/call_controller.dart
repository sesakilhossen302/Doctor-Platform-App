import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/network/api_client.dart';
import '../../core/services/realtime_service.dart';
import '../../data/models/call_models.dart';
import '../../data/repositories/call_repositories.dart';

/// What the call screen needs to know.
class CallArgs {
  CallArgs({
    required this.channel,
    required this.media,
    required this.peerName,
    this.peerSubtitle,
    this.peerPhoto,
    this.peerAvatarName,
    this.consultationId,
    this.callRequestId,
    this.waitingText,
  });

  final String channel;
  final CallMediaType media;
  final String peerName;

  /// Latin name used for the initials avatar (Bangla initials read poorly).
  final String? peerAvatarName;
  final String? peerSubtitle;
  final String? peerPhoto;

  /// Doctor leg (appointment call or call-center transfer). Hang-up ends this consultation.
  final String? consultationId;

  /// Patient side of a call-center call. Hang-up closes the whole call request.
  final String? callRequestId;

  /// Shown until the other side joins, e.g. "ডাক্তারকে কল করা হচ্ছে…".
  final String? waitingText;
}

enum CallPhase { preparing, waiting, connected, ended, error }

/// Owns the Agora engine for one call: permissions → token → join → media controls → leave.
class CallController extends GetxController {
  CallController(this.args);
  final CallArgs args;

  final _calls = CallRepository();
  final _center = CallCenterRepository();

  RtcEngine? engine;
  final phase = CallPhase.preparing.obs;
  final message = ''.obs;
  final remoteUids = <int>[].obs;
  final muted = false.obs;
  final cameraOff = false.obs;
  final speakerOn = true.obs;
  final elapsed = Duration.zero.obs;
  final localJoined = false.obs;

  Timer? _ticker;
  DateTime? _connectedAt;
  final _subs = <StreamSubscription>[];
  bool _closing = false;

  bool get isVideo => args.media == CallMediaType.video;

  @override
  void onInit() {
    super.onInit();
    message.value = args.waitingText ?? 'সংযোগ হচ্ছে…';
    _listenSignals();
    _start();
  }

  void _listenSignals() {
    final rt = Get.find<RealtimeService>();
    _subs.add(rt.on('call:status').listen((e) {
      if (args.consultationId == null || e.data['id'] != args.consultationId) return;
      switch (e.data['status']) {
        case 'ONGOING':
          if (phase.value == CallPhase.waiting) message.value = 'ডাক্তার কল ধরেছেন, সংযোগ হচ্ছে…';
        case 'REJECTED':
          _finish('ডাক্তার এখন কল ধরতে পারছেন না');
        case 'MISSED':
          _finish('ডাক্তার সাড়া দেননি। কিছুক্ষণ পর আবার চেষ্টা করুন।');
        case 'ENDED':
        case 'CANCELLED':
          _finish('কল শেষ হয়েছে');
      }
    }));
    _subs.add(rt.on('callrequest:status').listen((e) {
      if (args.callRequestId == null || e.data['id'] != args.callRequestId) return;
      if (e.data['status'] == 'COMPLETED' || e.data['status'] == 'CANCELLED') _finish('কল শেষ হয়েছে');
    }));
  }

  Future<void> _start() async {
    try {
      await _requestPermissions();
      final creds = await _calls.credentials(args.channel);
      final e = createAgoraRtcEngine();
      engine = e;
      await e.initialize(RtcEngineContext(appId: creds.appId, channelProfile: ChannelProfileType.channelProfileCommunication));
      e.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (_, _) {
          localJoined.value = true;
          if (phase.value == CallPhase.preparing) phase.value = CallPhase.waiting;
        },
        onUserJoined: (_, uid, _) {
          if (!remoteUids.contains(uid)) remoteUids.add(uid);
          _onConnected();
        },
        onUserOffline: (_, uid, _) {
          remoteUids.remove(uid);
          if (remoteUids.isEmpty && phase.value == CallPhase.connected) message.value = 'অপর পক্ষের সংযোগ বিচ্ছিন্ন হয়েছে…';
        },
        onError: (err, msg) => debugPrint('Agora error $err $msg'),
      ));
      await e.enableAudio();
      if (isVideo) {
        await e.enableVideo();
        await e.startPreview();
      }
      await e.joinChannel(
        token: creds.token ?? '',
        channelId: creds.channel,
        uid: creds.uid,
        options: ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishMicrophoneTrack: true,
          publishCameraTrack: isVideo,
          autoSubscribeAudio: true,
          autoSubscribeVideo: isVideo,
        ),
      );
      if (!kIsWeb) await e.setEnableSpeakerphone(isVideo);
      speakerOn.value = isVideo;
      if (phase.value == CallPhase.preparing) phase.value = CallPhase.waiting;
    } on ApiException catch (e) {
      _fail(e.statusCode == 503 ? 'ভিডিও/অডিও কল সার্ভারে এখনো চালু করা হয়নি (Agora App ID দরকার)।' : e.message);
    } catch (e) {
      _fail('কল চালু করা যায়নি: $e');
    }
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb) return; // the browser asks when the SDK opens the mic/camera
    final perms = [Permission.microphone, if (isVideo) Permission.camera];
    final res = await perms.request();
    if (res.values.any((s) => !s.isGranted)) {
      throw ApiException(isVideo ? 'ভিডিও কলের জন্য ক্যামেরা ও মাইক্রোফোনের অনুমতি দিন' : 'কলের জন্য মাইক্রোফোনের অনুমতি দিন');
    }
  }

  void _onConnected() {
    if (phase.value == CallPhase.connected) return;
    phase.value = CallPhase.connected;
    message.value = '';
    _connectedAt ??= DateTime.now();
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => elapsed.value = DateTime.now().difference(_connectedAt!));
  }

  Future<void> toggleMute() async {
    muted.toggle();
    await engine?.muteLocalAudioStream(muted.value);
  }

  Future<void> toggleCamera() async {
    cameraOff.toggle();
    await engine?.muteLocalVideoStream(cameraOff.value);
    await engine?.enableLocalVideo(!cameraOff.value);
  }

  Future<void> switchCamera() async => engine?.switchCamera();

  Future<void> toggleSpeaker() async {
    speakerOn.toggle();
    if (!kIsWeb) await engine?.setEnableSpeakerphone(speakerOn.value);
  }

  /// User pressed the red button.
  Future<void> hangUp() async {
    try {
      if (args.consultationId != null) {
        await _calls.end(args.consultationId!);
      } else if (args.callRequestId != null) {
        await _center.hangUp(args.callRequestId!);
      }
    } catch (_) {/* the server may already have closed it */}
    await _finish('কল শেষ হয়েছে');
  }

  Future<void> _finish(String text) async {
    if (_closing) return;
    _closing = true;
    message.value = text;
    phase.value = CallPhase.ended;
    await _leave();
    await Future.delayed(const Duration(milliseconds: 1600));
    if (Get.currentRoute.startsWith('/call')) Get.back(result: elapsed.value);
  }

  void _fail(String text) {
    message.value = text;
    phase.value = CallPhase.error;
    _leave();
  }

  Future<void> _leave() async {
    _ticker?.cancel();
    final e = engine;
    engine = null;
    if (e == null) return;
    try {
      await e.leaveChannel();
      await e.release();
    } catch (_) {}
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    _leave();
    super.onClose();
  }
}
