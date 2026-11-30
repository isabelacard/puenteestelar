import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

/// A card read from an NFC tag written as an NDEF text record `PE:<letra>:<mazo>`.
class PhoneNfcCard {
  const PhoneNfcCard({required this.char, required this.deck});

  final String char;
  final String deck; // 'DT' or 'ABC'
}

/// Reads Puente Estelar NFC cards with the phone's own NFC antenna (Android).
class PhoneNfcReader {
  static final _cardPattern =
      RegExp(r'PE:([^:\s]+):(DT|ABC)', caseSensitive: false);

  bool _running = false;
  String? _lastText;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);

  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Starts listening. Returns a status message for the log.
  Future<String> start(
    void Function(PhoneNfcCard card) onCard, {
    void Function(String info)? onUnknown,
  }) async {
    if (!isSupportedPlatform) return 'NFC no disponible en esta plataforma';
    if (_running) return 'NFC ya activo';

    final availability = await NfcManager.instance.checkAvailability();
    if (availability != NfcAvailability.enabled) {
      return availability == NfcAvailability.disabled
          ? 'NFC apagado: actívalo en los ajustes del teléfono'
          : 'Este teléfono no tiene NFC';
    }

    await NfcManager.instance.startSession(
      pollingOptions: {
        NfcPollingOption.iso14443,
        NfcPollingOption.iso15693,
      },
      onDiscovered: (tag) {
        final card = _parse(tag);
        if (card == null) {
          onUnknown?.call(_describe(tag));
          return;
        }
        final key = '${card.char}:${card.deck}';
        final now = DateTime.now();
        // Ignore the same card re-reported while it stays on the antenna.
        if (key == _lastText &&
            now.difference(_lastAt) < const Duration(milliseconds: 1500)) {
          return;
        }
        _lastText = key;
        _lastAt = now;
        onCard(card);
      },
    );
    _running = true;
    return 'NFC del teléfono activo: acerca una tarjeta';
  }

  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {
      // Session already closed.
    }
  }

  PhoneNfcCard? _parse(NfcTag tag) {
    final message = NdefAndroid.from(tag)?.cachedNdefMessage;
    if (message == null) return null;
    for (final record in message.records) {
      final text = utf8.decode(record.payload, allowMalformed: true);
      final match = _cardPattern.firstMatch(text);
      if (match != null) {
        return PhoneNfcCard(
          char: match.group(1)!.toUpperCase(),
          deck: match.group(2)!.toUpperCase(),
        );
      }
    }
    return null;
  }

  /// Why a tag was not accepted, for the session log.
  String _describe(NfcTag tag) {
    final message = NdefAndroid.from(tag)?.cachedNdefMessage;
    if (message == null || message.records.isEmpty) {
      return 'Tarjeta detectada pero vacía (sin texto NDEF). Escríbele PE:<letra>:<mazo>';
    }
    final text = message.records
        .map((r) => utf8.decode(r.payload, allowMalformed: true))
        .join(' | ');
    return 'Tarjeta detectada con otro formato: "$text"';
  }
}
