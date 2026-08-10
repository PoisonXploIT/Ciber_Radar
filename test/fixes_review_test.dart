import 'package:flutter_test/flutter_test.dart';
import 'package:ciber_radar/rf/services/cc1101/cc1101_calculator.dart';
import 'package:ciber_radar/rf/models/detected_signal.dart';
import 'package:ciber_radar/rf/services/signal_processing/signal_data.dart';
import 'package:ciber_radar/rf/services/file_parsers/flipper_sub_parser.dart';
import 'package:ciber_radar/rf/services/binary_file_parser.dart';
import 'package:ciber_radar/rf/services/binary_message_parser.dart';
import 'dart:typed_data';

void main() {
  group('A1: bandwidthToHex (algoritmo del driver ELECHOUSE)', () {
    final calc = CC1101Calculator();

    test('812 kHz → nibble "0" (MDMCFG4 0x00)', () {
      expect(calc.bandwidthToHex(812), '0');
    });

    test('650 kHz → nibble "1" (MDMCFG4 0x10)', () {
      expect(calc.bandwidthToHex(650), '1');
    });

    test('325 kHz → nibble "5" (MDMCFG4 0x50)', () {
      expect(calc.bandwidthToHex(325), '5');
    });

    test('NUNCA devuelve el valor en Hz (regresión del bug C6220)', () {
      final result = calc.bandwidthToHex(812);
      expect(result.length, 1); // un solo nibble
      expect(result.contains('C6220'), false);
    });

    test('el generador produce un byte válido: nibble + \'0\'', () {
      // flipper_sub_generator concatena '${bwHex}0'
      expect('${calc.bandwidthToHex(812)}0', '00');
      expect('${calc.bandwidthToHex(650)}0', '10');
      expect('${calc.bandwidthToHex(325)}0', '50');
    });
  });

  group('A9: DetectedSignal.fromJson idempotente', () {
    test('roundtrip toJson → fromJson conserva timestamp, rssi y módulo', () {
      final original = DetectedSignal(
        frequency: '433.92',
        modulation: 'ASK/OOK',
        rssi: -77,
        data: '010101',
        timestamp: DateTime(2026, 8, 10, 18, 53, 33),
        module: 1,
      );
      final restored = DetectedSignal.fromJson(original.toJson());
      expect(restored.rssi, -77);
      expect(restored.module, 1);
      expect(restored.timestamp, DateTime(2026, 8, 10, 18, 53, 33));
    });

    test('rssi como String (re-export JSON) no peta', () {
      final restored = DetectedSignal.fromJson({'rssi': '-80'});
      expect(restored.rssi, -80);
    });
  });

  group('A9: SignalData.isValid bandas CC1101', () {
    test('acepta frecuencias en las 3 bandas', () {
      expect(_signalAt(300).isValid, true);
      expect(_signalAt(433.92).isValid, true);
      expect(_signalAt(868.35).isValid, true);
      expect(_signalAt(925).isValid, true);
    });

    test('rechaza frecuencias en los huecos del chip (348-387, 464-779)', () {
      expect(_signalAt(350).isValid, false);
      expect(_signalAt(500).isValid, false);
      expect(_signalAt(700).isValid, false);
    });

    test('rechaza fuera de rango', () {
      expect(_signalAt(100).isValid, false);
      expect(_signalAt(1000).isValid, false);
    });
  });

  group('A8: parsers hostiles', () {
    String validSub(String dataRaw) =>
        'Filetype: Flipper SubGhz Key File\n'
        'Version: 1\n'
        'Frequency: 433920000\n'
        'Preset: FuriHalSubGhzPresetOok650Async\n'
        'Protocol: RAW\n'
        'Bit_RAW: 99999999\n'
        'Data_RAW: $dataRaw\n';

    test('.sub Bit_RAW gigante no cuelga ni aloca de más', () {
      final data = FlipperSubParser().parse(validSub('01 02 03 04 05'));
      // El parser debe completar sin lanzar, con datos presentes
      expect(data, isNotNull);
      // El binary/raw generado está capado (no 99 millones de bits)
      expect(data.raw == null || data.raw!.length <= 50000, true);
      expect(data.binary == null || data.binary!.length <= 50000, true);
    });

    test('.sub Data_RAW con miles de valores se capa', () {
      final huge = List.generate(100000, (i) => 'A5').join(' ');
      final data = FlipperSubParser().parse(validSub(huge));
      expect(data, isNotNull);
      // Cap de 50000 valores — el rawData no puede tener 100000
      expect(data.rawData == null || data.rawData!.length <= 50000, true);
    });

    test('binary_file_parser: fileCount hostil no cuelga', () {
      // Paquete pequeño con fileCount = 65535
      final packet = Uint8List.fromList([
        0x01, // packet type
        0x14, 0x00, // packetSize = 20
        0xFF, 0xFF, // fileCount = 65535 (hostil)
        0x00, 0x00, 0x00, // reserved
      ]);
      // Debe devolver null (tamaño insuficiente) sin colgarse
      final result = BinaryFileParser.parsePacket(packet);
      expect(result, null);
    });
  });

  group('Detector de inhibidores (0x95)', () {
    test('parse de BinaryInterferenceDetected (11 bytes)', () {
      final packet = Uint8List.fromList([
        0x95, // messageType
        0x01, // module
        0x00, 0xE6, 0xD9, 0x19, // frequency 433920000 Hz LE (0x19D9E600)
        0xB0, // rssi = -80 (int8)
        0x14, // sweeps = 20
        0x00, 0x00, 0x00, // reserved
      ]);
      final parsed = BinaryMessageParser.parseBinaryMessage(packet);
      expect(parsed, isNotNull);
      expect(parsed!['type'], 'InterferenceDetected');
      final data = parsed['data'] as Map<String, dynamic>;
      expect(data['module'], 1);
      expect(data['frequency'], 433920000);
      expect(data['rssi'], -80);
      expect(data['sweeps'], 20);
    });
  });
}

SignalData _signalAt(double freq) =>
    SignalData(frequency: freq, raw: '010203');
