import 'dart:async';

import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../constants/app_config.dart';
import '../network/api_client.dart';
import 'storage_service.dart';

class RealtimeEvent {
  RealtimeEvent(this.name, this.data);
  final String name;
  final Map<String, dynamic> data;
}

/// Push-only connection to the API (/realtime): incoming calls, call status, call-center status.
/// Every action still goes through REST; this only tells the app that something changed.
class RealtimeService extends GetxService {
  static const events = ['call:incoming', 'call:status', 'callrequest:status'];

  io.Socket? _socket;
  final _controller = StreamController<RealtimeEvent>.broadcast();
  final connected = false.obs;

  Stream<RealtimeEvent> on(String name) => _controller.stream.where((e) => e.name == name);

  void connect() {
    final token = Get.find<StorageService>().accessToken;
    if (token == null) return;
    disconnect();
    final uri = Uri.parse(AppConfig.apiUrl);
    final socket = io.io(
      '${uri.scheme}://${uri.authority}/realtime',
      io.OptionBuilder().setTransports(['websocket']).setAuth({'token': token}).disableAutoConnect().enableReconnection().build(),
    );
    socket.onConnect((_) => connected.value = true);
    socket.onDisconnect((_) => connected.value = false);
    // Access tokens are short-lived: refresh once via any authenticated call, then reconnect.
    socket.on('auth:error', (_) async {
      try {
        await Get.find<ApiClient>().get('/auth/me');
        connect();
      } catch (_) {}
    });
    for (final name in events) {
      socket.on(name, (data) {
        if (data is Map) _controller.add(RealtimeEvent(name, Map<String, dynamic>.from(data)));
      });
    }
    socket.connect();
    _socket = socket;
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    connected.value = false;
  }

  @override
  void onClose() {
    disconnect();
    _controller.close();
    super.onClose();
  }
}
