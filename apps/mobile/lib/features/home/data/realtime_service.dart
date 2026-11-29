import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/config/env.dart';

enum RealtimeConnectionState { disconnected, connecting, connected, error }

class RealtimeState {
  const RealtimeState({
    this.status = RealtimeConnectionState.disconnected,
    this.events = const [],
    this.errorMessage,
  });

  final RealtimeConnectionState status;
  final List<String> events;
  final String? errorMessage;

  RealtimeState copyWith({
    RealtimeConnectionState? status,
    List<String>? events,
    String? errorMessage,
  }) {
    return RealtimeState(
      status: status ?? this.status,
      events: events ?? this.events,
      errorMessage: errorMessage,
    );
  }
}

class RealtimeController extends Notifier<RealtimeState> {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;

  @override
  RealtimeState build() {
    ref.onDispose(_disposeSocket);
    return const RealtimeState();
  }

  void connect({String room = 'lobby'}) {
    _disposeSocket();
    state = state.copyWith(
      status: RealtimeConnectionState.connecting,
      errorMessage: null,
    );

    try {
      final uri = Env.wsUri(room);
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      _subscription = channel.stream.listen(
        (event) {
          final updated = ['← $event', ...state.events].take(30).toList();
          state = state.copyWith(
            status: RealtimeConnectionState.connected,
            events: updated,
            errorMessage: null,
          );
        },
        onError: (Object err) {
          state = state.copyWith(
            status: RealtimeConnectionState.error,
            errorMessage: err.toString(),
          );
        },
        onDone: () {
          if (state.status != RealtimeConnectionState.error) {
            state = state.copyWith(
              status: RealtimeConnectionState.disconnected,
            );
          }
        },
      );

      unawaited(
        channel.ready.then((_) {
          if (_channel == channel) {
            state = state.copyWith(
              status: RealtimeConnectionState.connected,
              events: ['• Conectado a $uri', ...state.events].take(30).toList(),
              errorMessage: null,
            );
          }
        }).catchError((Object err) {
          if (_channel == channel) {
            state = state.copyWith(
              status: RealtimeConnectionState.error,
              errorMessage: err.toString(),
            );
          }
        }),
      );
    } catch (err) {
      state = state.copyWith(
        status: RealtimeConnectionState.error,
        errorMessage: err.toString(),
      );
    }
  }

  void sendPing() {
    _sendJson({'type': 'ping'});
  }

  void sendMessage(String content, {String sender = 'flutter-client'}) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return;
    _sendJson({'type': 'message', 'sender': sender, 'content': trimmed});
  }

  void _sendJson(Map<String, dynamic> payload) {
    final channel = _channel;
    if (channel == null || state.status != RealtimeConnectionState.connected) {
      return;
    }
    final encoded = jsonEncode(payload);
    channel.sink.add(encoded);
    state = state.copyWith(
      events: ['→ $encoded', ...state.events].take(30).toList(),
    );
  }

  void disconnect() {
    _disposeSocket();
    state = state.copyWith(
      status: RealtimeConnectionState.disconnected,
      events: ['• Desconectado', ...state.events].take(30).toList(),
      errorMessage: null,
    );
  }

  void _disposeSocket() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }
}

final realtimeProvider =
    NotifierProvider<RealtimeController, RealtimeState>(RealtimeController.new);
