import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:ciber_radar/rf/providers/firmware_protocol.dart';
import 'package:ciber_radar/rf/services/binary_message_parser.dart';

/// Tests de protocolo app ↔ firmware Evil Crow RF.
/// Verifica el encoding de comandos byte a byte contra el formato que
/// parsea el firmware (BleAdapter.cpp: header 7B + XOR checksum) y el
/// decoding de notificaciones (0x90/0x92/0xC4...).
void main() {
  group('Enhanced command framing (app → firmware)', () {
    test('getState: header + type 0x01 + checksum XOR', () {
      final cmd = FirmwareBinaryProtocol.createGetStateCommand();
      // [AA][01][00][00][00][00][00][01][checksum]
      expect(cmd.length, 9);
      expect(cmd[0], 0xAA); // magic
      expect(cmd[1], 0x01); // type data
      expect(cmd[5], 1);    // data len low = 1 (solo messageType)
      expect(cmd[6], 0);    // data len high
      expect(cmd[7], 0x01); // messageType = MSG_GET_STATE
      // checksum = XOR de todos menos el último
      int xor = 0;
      for (int i = 0; i < cmd.length - 1; i++) { xor ^= cmd[i]; }
      expect(cmd[cmd.length - 1], xor);
    });

    test('requestScan: RSSI negativo codificado two\'s complement (fix & 0xFF)', () {
      final cmd = FirmwareBinaryProtocol.createRequestScanCommand(-80, 0);
      // payload = [module=0][rssi=-80 → 0xB0]
      expect(cmd[7], 0x02); // messageType = MSG_REQUEST_SCAN
      expect(cmd[8], 0);    // module 0
      expect(cmd[9], 0xB0); // -80 & 0xFF = 0xB0 — el firmware lo lee como int8 = -80
      // verificación checksum
      int xor = 0;
      for (int i = 0; i < cmd.length - 1; i++) { xor ^= cmd[i]; }
      expect(cmd[cmd.length - 1], xor);
    });

    test('requestScan con módulo 1 y RSSI -100', () {
      final cmd = FirmwareBinaryProtocol.createRequestScanCommand(-100, 1);
      expect(cmd[8], 1);
      expect(cmd[9], 0x9C); // -100 & 0xFF
    });

    test('frequencySearch: [module][rssi&0xFF][bg]', () {
      final cmd = FirmwareBinaryProtocol.createFrequencySearchCommand(1, -65);
      expect(cmd[7], 0x11); // MSG_FREQUENCY_SEARCH
      expect(cmd[8], 1);    // module
      expect(cmd[9], 0xBF); // -65 & 0xFF
      expect(cmd[10], 0);   // no background
    });

    test('transmitBinary: header 12B + data utf8 + checksum', () {
      final cmd = FirmwareBinaryProtocol.createTransmitBinaryCommand(
        433.92, 100, '1010', module: 1, modulation: 2, deviation: 0, repeatCount: 3);
      // data = [msgType 0x06][freq:4][pulse:1][module:1][mod:1][dev:4][repeat:1][data:4] = 17
      expect(cmd[7], 0x06); // MSG_TRANSMIT_BINARY
      expect(cmd.length, 7 + 17 + 1);
      // freq 433.92 float32 LE
      final freqBytes = cmd.sublist(8, 12);
      final f = ByteData.sublistView(freqBytes).getFloat32(0, Endian.little);
      expect(f, closeTo(433.92, 0.001));
      expect(cmd[12], 100); // pulseDuration
      expect(cmd[13], 1);   // module
      expect(cmd[14], 2);   // modulation ASK/OOK
      expect(cmd[19], 3);   // repeatCount
      // data
      expect(String.fromCharCodes(cmd.sublist(20, 24)), '1010');
      // checksum
      int xor = 0;
      for (int i = 0; i < cmd.length - 1; i++) { xor ^= cmd[i]; }
      expect(cmd[cmd.length - 1], xor);
    });
  });

  group('Notification parsing (firmware → app)', () {
    // Ruta real: parseResponse (framing) → payloadBytes →
    // BinaryMessageParser.parseBinaryMessage (tipado)
    // Construye un paquete framed igual que el firmware (BleAdapter.cpp):
    // [AA][01][chunkId][chunkNum][totalChunks][len:2][data...][checksumXOR]
    Uint8List frame(List<int> payload) {
      final p = Uint8List.fromList(payload);
      final packet = Uint8List(7 + p.length + 1);
      packet[0] = 0xAA;
      packet[1] = 0x01;
      packet[2] = 0; // chunkId
      packet[3] = 1; // chunkNum
      packet[4] = 1; // totalChunks
      packet[5] = p.length & 0xFF;
      packet[6] = (p.length >> 8) & 0xFF;
      for (int i = 0; i < p.length; i++) { packet[7 + i] = p[i]; }
      int xor = 0;
      for (int i = 0; i < packet.length - 1; i++) { xor ^= packet[i]; }
      packet[packet.length - 1] = xor;
      return packet;
    }

    test('SignalDetected 0x90 → type SignalDetected (ruta completa)', () {
      // payload: [0x90][module][freq:4][rssi:1][dataLen:2][data]
      final payload = Uint8List.fromList(
          [0x90, 0x00, 0x66, 0xD6, 0xD3, 0x43, 0xB0, 0x0A, 0x00, 0x31, 0x30, 0x31, 0x30]);
      final framed = frame(payload);
      // 1) parseResponse valida el framing
      final resp = FirmwareBinaryProtocol.parseResponse(framed);
      expect(resp['isBinary'], true);
      expect(resp['payloadBytes'], payload);
      // 2) parseBinaryMessage extrae el tipo
      final typed = BinaryMessageParser.parseBinaryMessage(resp['payloadBytes'] as Uint8List);
      expect(typed, isNotNull);
      expect(typed!['type'], 'SignalDetected');
    });

    test('SdrStatus 0xC4 → active flag (ruta completa)', () {
      final payload = Uint8List.fromList([0xC4, 0x01, 0x00, 0x80, 0xF6, 0x05, 0x00, 0x02]);
      final resp = FirmwareBinaryProtocol.parseResponse(frame(payload));
      final typed = BinaryMessageParser.parseBinaryMessage(resp['payloadBytes'] as Uint8List);
      expect(typed, isNotNull);
      expect(typed!['type'], 'SdrStatus');
      expect((typed['data'] as Map)['active'], true);
    });

    test('SignalSent 0x92 corto no revienta', () {
      final resp = FirmwareBinaryProtocol.parseResponse(frame([0x92, 0x00]));
      final typed = BinaryMessageParser.parseBinaryMessage(resp['payloadBytes'] as Uint8List);
      expect(typed, isNotNull);
      expect(typed!['type'], 'SignalSent');
    });

    test('checksum incorrecto → parseResponse lanza (el firmware verifica igual)', () {
      final raw = frame([0x90, 0x00]);
      raw[raw.length - 1] ^= 0xFF; // corromper checksum
      expect(() => FirmwareBinaryProtocol.parseResponse(raw), throwsException);
    });

    test('SignalDetected con tipo 0x90 se despacha como binario SIEMPRE (>= 0x80)', () {
      // Verifica que el umbral isBinary (payload[0] >= 0x80) no pierde 0x90
      final resp = FirmwareBinaryProtocol.parseResponse(frame([0x90, 0x01, 0x00]));
      expect(resp['isBinary'], true, reason: '0x90 >= 0x80 debe ser binario');
      expect(resp['payloadBytes'], isNotNull);
    });
  });
}
