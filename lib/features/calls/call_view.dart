import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/common.dart';
import 'call_controller.dart';

/// Full-screen call UI. Video: remote full screen + local preview. Audio: avatar + timer.
class CallView extends GetView<CallController> {
  const CallView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1220),
        body: Obx(() {
          final showRemoteVideo = c.isVideo && c.phase.value == CallPhase.connected && c.remoteUids.isNotEmpty && c.engine != null;
          return Stack(children: [
            // Background: remote video or calm gradient.
            Positioned.fill(
              child: showRemoteVideo
                  ? AgoraVideoView(
                      controller: VideoViewController.remote(
                        rtcEngine: c.engine!,
                        canvas: VideoCanvas(uid: c.remoteUids.first),
                        connection: RtcConnection(channelId: c.args.channel),
                      ),
                    )
                  : const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0D3B37), Color(0xFF0B1220)]),
                      ),
                    ),
            ),
            if (!showRemoteVideo) _PeerInfo(c: c),
            if (showRemoteVideo) _TopBar(c: c),
            // Local camera preview.
            if (c.isVideo && c.localJoined.value && !c.cameraOff.value && c.engine != null && c.phase.value != CallPhase.ended)
              Positioned(
                right: 16,
                top: MediaQuery.of(context).padding.top + 16,
                width: 108,
                height: 152,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AgoraVideoView(controller: VideoViewController(rtcEngine: c.engine!, canvas: const VideoCanvas(uid: 0))),
                ),
              ),
            Positioned(left: 0, right: 0, bottom: 0, child: _Controls(c: c)),
          ]);
        }),
      ),
    );
  }
}

String _fmt(Duration d) {
  final m = bnNumber(d.inMinutes, grouped: false).padLeft(2, '০');
  final s = bnNumber(d.inSeconds % 60, grouped: false).padLeft(2, '০');
  return '$m:$s';
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.c});
  final CallController c;
  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      top: MediaQuery.of(context).padding.top + 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(999)),
        child: Obx(() => Text('${c.args.peerName} · ${_fmt(c.elapsed.value)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
      ),
    );
  }
}

class _PeerInfo extends StatelessWidget {
  const _PeerInfo({required this.c});
  final CallController c;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: SafeArea(
        child: Column(children: [
          const SizedBox(height: 70),
          Obx(() => _Pulse(active: c.phase.value == CallPhase.waiting || c.phase.value == CallPhase.preparing, child: DoctorAvatar(name: c.args.peerAvatarName ?? c.args.peerName, photoUrl: c.args.peerPhoto, size: 120))),
          const SizedBox(height: 28),
          Text(c.args.peerName, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
          if (c.args.peerSubtitle != null) ...[
            const SizedBox(height: 4),
            Text(c.args.peerSubtitle!, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 15)),
          ],
          const SizedBox(height: 18),
          Obx(() {
            final p = c.phase.value;
            if (p == CallPhase.connected) {
              return Column(children: [
                Text(_fmt(c.elapsed.value), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: 1)),
                const SizedBox(height: 6),
                Text(c.isVideo ? 'অপর পক্ষের ক্যামেরা বন্ধ' : 'অডিও কল চলছে', style: TextStyle(color: Colors.white.withValues(alpha: 0.6))),
                if (c.message.value.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(c.message.value, style: const TextStyle(color: Color(0xFFFBBF24)))),
              ]);
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                c.message.value,
                textAlign: TextAlign.center,
                style: TextStyle(color: p == CallPhase.error ? const Color(0xFFFCA5A5) : Colors.white.withValues(alpha: 0.8), fontSize: 15.5, height: 1.5),
              ),
            );
          }),
        ]),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 200,
      child: Stack(alignment: Alignment.center, children: [
        if (widget.active)
          AnimatedBuilder(
            animation: _a,
            builder: (_, _) => Stack(alignment: Alignment.center, children: [
              for (final offset in [0.0, 0.5])
                Builder(builder: (_) {
                  final t = (_a.value + offset) % 1;
                  return Container(
                    width: 120 + 80 * t,
                    height: 120 + 80 * t,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary.withValues(alpha: 0.35 * (1 - t))),
                  );
                }),
            ]),
          ),
        widget.child,
      ]),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.c});
  final CallController c;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)]),
      ),
      child: Obx(() {
        final ended = c.phase.value == CallPhase.ended || c.phase.value == CallPhase.error;
        if (ended) {
          return SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: () => Get.back(), style: ElevatedButton.styleFrom(backgroundColor: Colors.white24), child: const Text('ফিরে যান')),
          );
        }
        return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _RoundButton(icon: c.muted.value ? Icons.mic_off_rounded : Icons.mic_rounded, label: c.muted.value ? 'মাইক বন্ধ' : 'মাইক', active: c.muted.value, onTap: c.toggleMute),
          if (c.isVideo) _RoundButton(icon: c.cameraOff.value ? Icons.videocam_off_rounded : Icons.videocam_rounded, label: 'ক্যামেরা', active: c.cameraOff.value, onTap: c.toggleCamera),
          if (c.isVideo) _RoundButton(icon: Icons.cameraswitch_rounded, label: 'ঘোরান', onTap: c.switchCamera),
          if (!c.isVideo) _RoundButton(icon: c.speakerOn.value ? Icons.volume_up_rounded : Icons.hearing_rounded, label: 'স্পিকার', active: c.speakerOn.value, onTap: c.toggleSpeaker),
          _RoundButton(icon: Icons.call_end_rounded, label: 'শেষ', color: const Color(0xFFDC2626), onTap: c.hangUp, big: true),
        ]);
      }),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap, this.active = false, this.color, this.big = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color? color;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final size = big ? 68.0 : 56.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Material(
        color: color ?? (active ? Colors.white : Colors.white.withValues(alpha: 0.16)),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, color: color != null ? Colors.white : (active ? const Color(0xFF0B1220) : Colors.white), size: big ? 30 : 24)),
        ),
      ),
      const SizedBox(height: 8),
      Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
    ]);
  }
}
