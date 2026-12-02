import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/config/env.dart';
import 'phone_nfc_reader.dart';

enum BoxConnectionStatus { disconnected, connecting, connected, error }

enum Esp32SyncStatus { disconnected, checking, synced }

sealed class BoxHardwareEvent {
  const BoxHardwareEvent();
}

class BoxReadyEvent extends BoxHardwareEvent {
  const BoxReadyEvent({required this.slots});

  final int slots;
}

class BoxSlotEvent extends BoxHardwareEvent {
  const BoxSlotEvent({required this.slot});

  final int slot;
}

class BoxButtonEvent extends BoxHardwareEvent {
  const BoxButtonEvent({required this.approved, required this.slot});

  final bool approved;
  final int slot;
}

class BoxNfcCardEvent extends BoxHardwareEvent {
  const BoxNfcCardEvent({required this.char, this.deck});

  final String char;
  final String? deck; // 'DT' (dactylology) or 'ABC' (alphabet)
}

class BoxPongEvent extends BoxHardwareEvent {
  const BoxPongEvent({required this.slot});

  final int slot;
}

class BoxHardwareState {
  const BoxHardwareState({
    this.status = BoxConnectionStatus.disconnected,
    this.esp32Sync = Esp32SyncStatus.disconnected,
    this.room = 'box-default',
    this.activeSlot = 0,
    this.lastCommandSent,
    this.logs = const [],
  });

  final BoxConnectionStatus status;
  final Esp32SyncStatus esp32Sync;
  final String room;
  final int activeSlot;
  final String? lastCommandSent;
  final List<String> logs;

  bool get isEsp32Synced =>
      status == BoxConnectionStatus.connected &&
      esp32Sync == Esp32SyncStatus.synced;

  BoxHardwareState copyWith({
    BoxConnectionStatus? status,
    Esp32SyncStatus? esp32Sync,
    String? room,
    int? activeSlot,
    String? lastCommandSent,
    List<String>? logs,
  }) {
    return BoxHardwareState(
      status: status ?? this.status,
      esp32Sync: esp32Sync ?? this.esp32Sync,
      room: room ?? this.room,
      activeSlot: activeSlot ?? this.activeSlot,
      lastCommandSent: lastCommandSent ?? this.lastCommandSent,
      logs: logs ?? this.logs,
    );
  }
}

class BoxHardwareNotifier extends Notifier<BoxHardwareState> {
  final StreamController<BoxHardwareEvent> _eventController =
      StreamController<BoxHardwareEvent>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  Timer? _esp32TimeoutTimer;
  bool _manualDisconnect = false;
  bool _heartbeatEnabled = false;
  bool _manualPingPending = false;
  int _missedPings = 0;
  // Steady box mode for the current stage ('0', 'SLOT:1', 'SLOT:2',
  // 'VALIDAR'). Resent on every (re)connect and when the box reboots.
  String _mode = '0';
  final PhoneNfcReader _nfc = PhoneNfcReader();

  static const _heartbeatInterval = Duration(seconds: 8);
  static const _pongTimeout = Duration(seconds: 3, milliseconds: 500);

  Stream<BoxHardwareEvent> get events => _eventController.stream;

  @override
  BoxHardwareState build() {
    ref.onDispose(() {
      _manualDisconnect = true;
      _heartbeatEnabled = false;
      _reconnectTimer?.cancel();
      _cancelSyncTimers();
      _disposeSocket();
      _nfc.stop();
      _eventController.close();
    });
    return const BoxHardwareState();
  }

  void connect({String room = 'box-default'}) {
    _manualDisconnect = false;
    _heartbeatEnabled = true;
    _missedPings = 0;
    _reconnectTimer?.cancel();
    _cancelSyncTimers();
    _disposeSocket();

    state = state.copyWith(
      status: BoxConnectionStatus.connecting,
      esp32Sync: Esp32SyncStatus.checking,
      room: room,
    );

    unawaited(_startPhoneNfc());

    try {
      final uri = Env.wsUri(room);
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      _subscription = channel.stream.listen(
        _handleIncomingMessage,
        onError: (Object err) {
          if (_channel != channel) return;
          _cancelSyncTimers();
          _appendLog('WS error: $err');
          state = state.copyWith(
            status: BoxConnectionStatus.error,
            esp32Sync: Esp32SyncStatus.disconnected,
          );
          _scheduleReconnect(room);
        },
        onDone: () {
          if (_channel != channel) return;
          _cancelSyncTimers();
          state = state.copyWith(
            status: BoxConnectionStatus.disconnected,
            esp32Sync: Esp32SyncStatus.disconnected,
          );
          _scheduleReconnect(room);
        },
      );

      unawaited(
        channel.ready.then((_) {
          if (_channel == channel) {
            _appendLog('WS conectado ($room)');
            state = state.copyWith(
              status: BoxConnectionStatus.connected,
              esp32Sync: Esp32SyncStatus.checking,
            );
            sendCommand(_mode);
            _sendSilentPing();
            _startHeartbeat();
          }
        }).catchError((Object _) {
          if (_channel == channel) {
            _cancelSyncTimers();
            state = state.copyWith(
              status: BoxConnectionStatus.disconnected,
              esp32Sync: Esp32SyncStatus.disconnected,
            );
            _scheduleReconnect(room);
          }
        }),
      );
    } catch (err) {
      _cancelSyncTimers();
      _appendLog('WS init error: $err');
      state = state.copyWith(
        status: BoxConnectionStatus.error,
        esp32Sync: Esp32SyncStatus.disconnected,
      );
      _scheduleReconnect(room);
    }
  }

  void disconnect() {
    _manualDisconnect = true;
    _heartbeatEnabled = false;
    _reconnectTimer?.cancel();
    _cancelSyncTimers();
    _disposeSocket();
    _nfc.stop();
    state = state.copyWith(
      status: BoxConnectionStatus.disconnected,
      esp32Sync: Esp32SyncStatus.disconnected,
    );
  }

  /// Stops periodic ESP32 ping checks when leaving an active session so the
  /// Durable Object WebSocket can hibernate cleanly.
  void stopHeartbeat() {
    _heartbeatEnabled = false;
    _cancelSyncTimers();
  }

  Future<void> _startPhoneNfc() async {
    if (!PhoneNfcReader.isSupportedPlatform) return;
    try {
      final status = await _nfc.start(
        _onPhoneNfcCard,
        onUnknown: (info) => _appendLog('NFC: $info'),
      );
      _appendLog(status);
    } catch (err) {
      _appendLog('NFC error: $err');
    }
  }

  /// A card read by this phone: feed the local session and relay it to the
  /// room so the web/other devices receive the same `NFC` event.
  void _onPhoneNfcCard(PhoneNfcCard card) {
    _appendLog('NFC: ${card.char} (${card.deck})');
    _eventController.add(BoxNfcCardEvent(char: card.char, deck: card.deck));
    final channel = _channel;
    if (channel != null && state.status == BoxConnectionStatus.connected) {
      channel.sink.add(
        jsonEncode({'evt': 'NFC', 'char': card.char, 'deck': card.deck}),
      );
    }
  }

  void _scheduleReconnect(String room) {
    if (_manualDisconnect) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), () {
      if (!_manualDisconnect) {
        connect(room: room);
      }
    });
  }

  void _handleIncomingMessage(dynamic raw) {
    final text = raw is String ? raw : raw.toString();
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) return;
      final map = Map<String, dynamic>.from(decoded);
      final evt = (map['evt'] as String?)?.toUpperCase();
      if (evt == null) return;

      if (evt != 'PONG' || _manualPingPending) {
        _appendLog('← $text');
      }

      switch (evt) {
        case 'READY':
          _markEsp32Synced();
          final slots = ((map['slots'] as num?) ?? 2).toInt();
          sendCommand(_mode);
          _eventController.add(BoxReadyEvent(slots: slots));
        case 'SLOT':
          _markEsp32Synced();
          final val = ((map['val'] as num?) ?? 0).toInt();
          state = state.copyWith(activeSlot: val);
          _eventController.add(BoxSlotEvent(slot: val));
        case 'BTN':
          _markEsp32Synced();
          final res = (map['res'] as String?)?.toUpperCase() ?? '';
          final slot = ((map['slot'] as num?) ?? state.activeSlot).toInt();
          if (res == 'BIEN' || res == 'MAL') {
            _eventController.add(
              BoxButtonEvent(approved: res == 'BIEN', slot: slot),
            );
          }
        case 'NFC':
          final rawChar =
              (map['char'] ?? map['letter'] ?? map['val'] ?? '').toString();
          final deck = (map['deck'] as String?)?.toUpperCase();
          if (rawChar.trim().isNotEmpty) {
            _eventController.add(
              BoxNfcCardEvent(char: rawChar.trim(), deck: deck),
            );
          }
        case 'PONG':
          _manualPingPending = false;
          _markEsp32Synced();
          final slot = ((map['slot'] as num?) ?? 0).toInt();
          state = state.copyWith(activeSlot: slot);
          final modo = (map['modo'] as String?)?.toUpperCase();
          if (modo != null && modo != _expectedEsp32Modo(_mode)) {
            sendCommand(_mode);
          }
          _eventController.add(BoxPongEvent(slot: slot));
        case 'TEST_OK':
          _markEsp32Synced();
      }
    } catch (_) {
      // Ignore malformed payloads
    }
  }

  void sendCommand(String cmd) {
    final clean = cmd.trim().toUpperCase();
    if (clean.isEmpty) return;

    int nextSlot = state.activeSlot;
    if (clean == '0' || clean == 'IDLE' || clean == 'VALIDAR') {
      nextSlot = 0;
    } else if (clean == '1' || clean == 'SLOT:1') {
      nextSlot = 1;
    } else if (clean == '2' || clean == 'SLOT:2') {
      nextSlot = 2;
    }

    final channel = _channel;
    if (channel != null && state.status == BoxConnectionStatus.connected) {
      channel.sink.add(jsonEncode({'type': 'esp32_cmd', 'cmd': clean}));
    }

    _appendLog('→ $clean');
    state = state.copyWith(
      activeSlot: nextSlot,
      lastCommandSent: clean,
    );
  }

  /// Sets the steady LED mode for the current stage. Deduplicated: the box
  /// only hears about real changes; one-shot effects (BIEN/MAL/WIN) go through
  /// [sendCommand] and play on top of this mode.
  void setMode(String mode) {
    final clean = mode.trim().toUpperCase();
    if (clean == _mode) return;
    _mode = clean;
    sendCommand(clean);
  }

  void setSlot(int slot) {
    if (slot == 0) {
      setMode('0');
    } else if (slot == 1 || slot == 2) {
      setMode('SLOT:$slot');
    }
  }

  void triggerOk() => sendCommand('BIEN');

  void triggerError() => sendCommand('MAL');

  void triggerVictory() => sendCommand('WIN');

  void ping() {
    _manualPingPending = true;
    sendCommand('PING');
    _armPongTimeout();
  }

  void _sendSilentPing() {
    final channel = _channel;
    if (channel == null || state.status != BoxConnectionStatus.connected) {
      return;
    }
    try {
      channel.sink.add(jsonEncode({'type': 'esp32_cmd', 'cmd': 'PING'}));
    } catch (_) {
      return;
    }
    _armPongTimeout();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    if (!_heartbeatEnabled) return;
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (!_heartbeatEnabled || state.status != BoxConnectionStatus.connected) {
        return;
      }
      _sendSilentPing();
    });
  }

  void _armPongTimeout() {
    _esp32TimeoutTimer?.cancel();
    _esp32TimeoutTimer = Timer(_pongTimeout, () {
      if (state.status != BoxConnectionStatus.connected) return;
      _missedPings += 1;
      final wasSynced = state.esp32Sync == Esp32SyncStatus.synced;
      final shouldMarkDisconnected =
          state.esp32Sync == Esp32SyncStatus.checking || _missedPings >= 2;
      if (shouldMarkDisconnected &&
          state.esp32Sync != Esp32SyncStatus.disconnected) {
        if (wasSynced) {
          _appendLog('ESP32 sin respuesta');
        }
        state = state.copyWith(esp32Sync: Esp32SyncStatus.disconnected);
      }
    });
  }

  void _markEsp32Synced() {
    _esp32TimeoutTimer?.cancel();
    _esp32TimeoutTimer = null;
    _missedPings = 0;
    if (state.status != BoxConnectionStatus.connected) return;
    if (state.esp32Sync != Esp32SyncStatus.synced) {
      _appendLog('ESP32 sincronizado');
      state = state.copyWith(esp32Sync: Esp32SyncStatus.synced);
    }
  }

  void _cancelSyncTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _esp32TimeoutTimer?.cancel();
    _esp32TimeoutTimer = null;
  }

  static String _expectedEsp32Modo(String mode) => switch (mode) {
        '1' || 'SLOT:1' => 'GUIA',
        '2' || 'SLOT:2' => 'NINO',
        'VALIDAR' => 'VALIDAR',
        _ => 'ESPERA',
      };

  /// Emits a simulated NFC card into the exact same hardware event stream.
  void simulateNfcCard(String char, {String? deck}) {
    final clean = char.trim();
    if (clean.isEmpty) return;
    _appendLog('SIM NFC: $clean${deck != null ? ' ($deck)' : ''}');
    _eventController.add(BoxNfcCardEvent(char: clean, deck: deck));
  }

  /// Emits a simulated Verde (BIEN) or Rojo (MAL) button press.
  void simulateButton({required bool approved}) {
    final label = approved ? 'BIEN' : 'MAL';
    _appendLog('SIM BTN: $label');
    _eventController.add(
      BoxButtonEvent(approved: approved, slot: state.activeSlot),
    );
  }

  void _appendLog(String entry) {
    final updated = [entry, ...state.logs].take(20).toList(growable: false);
    state = state.copyWith(logs: updated);
  }

  void _disposeSocket() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }
}

final boxHardwareProvider =
    NotifierProvider<BoxHardwareNotifier, BoxHardwareState>(
  BoxHardwareNotifier.new,
);
