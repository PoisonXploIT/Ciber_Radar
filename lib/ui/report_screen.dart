import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme.dart';
import '../services/report_service.dart';
import '../services/scanner_service.dart';
import '../services/lan_service.dart';
import '../services/cell_service.dart';
import '../services/sensor_service.dart';
import '../rf/providers/ble_provider.dart';
import '../rf/providers/firmware_protocol.dart';

class ReportScreen extends StatefulWidget {
  final ScannerService scannerService;

  const ReportScreen({super.key, required this.scannerService});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late ReportService _reportService; // NO final: se recrea en cada auditoría con datos RF frescos
  bool _scanning = false;
  String _status = "LISTO PARA AUDITAR";
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    // Use shared scanner service -- not a new instance
    _reportService = ReportService(
      scannerService: widget.scannerService,
      lanService: LanService(),
      cellService: CellService(),
      sensorService: SensorService(),
      // RF data (Evil Crow) — se re-lee en cada auditoría
      rfSignals: [],
      rfSdFiles: [],
    );
  }

  /// Espera a que el fileList del provider cambie (evento real) en vez de
  /// un delay fijo — el listado SD puede tardar más con tarjetas lentas.
  Future<void> _waitForFileList(BleProvider ble, {int timeoutMs = 6000}) async {
    final initialSignature = ble.fileList.length;
    final deadline = DateTime.now().add(Duration(milliseconds: timeoutMs));
    while (DateTime.now().isBefore(deadline)) {
      if (ble.fileList.length != initialSignature && ble.fileList.isNotEmpty) {
        return;
      }
      await Future.delayed(const Duration(milliseconds: 200));
    }
  }

  /// Recoge los datos RF actuales del BleProvider (si hay Evil Crow conectado).
  /// Si está conectado, lanza un SCAN RF automático (módulos 0+1, -80 dBm,
  /// 8s) + lista la carpeta RECORDS de la SD — para que el reporte siempre
  /// tenga datos frescos — igual que el auditor rescanea WiFi/BLE/LAN.
  Future<void> _collectRfData(Function(String) onStatus) async {
    final ble = Provider.of<BleProvider>(context, listen: false);
    if (!ble.isConnected) {
      _reportService = ReportService(
        scannerService: widget.scannerService,
        lanService: LanService(),
        cellService: CellService(),
        sensorService: SensorService(),
        rfSignals: [],
        rfSdFiles: [],
      );
      return;
    }

    onStatus("ESCANEANDO ESPECTRO RF (EVIL CROW)...");
    try {
      // Limpiar detecciones previas (método del provider, A6: no mutar
      // la lista desde fuera) para que el reporte solo contenga lo
      // capturado DURANTE la auditoría.
      ble.clearDetectedSignals();
      final cmd0 = FirmwareBinaryProtocol.createRequestScanCommand(-80, 0);
      final cmd1 = FirmwareBinaryProtocol.createRequestScanCommand(-80, 1);
      await ble.sendBinaryCommand(cmd0);
      await ble.sendBinaryCommand(cmd1);
      await Future.delayed(const Duration(seconds: 8));
      // Parar el scan
      await ble.sendBinaryCommand(FirmwareBinaryProtocol.createRequestIdleCommand(0));
      await ble.sendBinaryCommand(FirmwareBinaryProtocol.createRequestIdleCommand(1));
      await Future.delayed(const Duration(milliseconds: 500));
      // Listar grabaciones de la SD (RECORDS) — espera por evento, no fija
      await ble.sendBinaryCommand(
          FirmwareBinaryProtocol.createGetFilesListCommand('/DATA/RECORDS', pathType: 0));
      await _waitForFileList(ble);
    } catch (e) {
      debugPrint('RF scan en auditoría falló: $e');
    }

    _reportService = ReportService(
      scannerService: widget.scannerService,
      lanService: LanService(),
      cellService: CellService(),
      sensorService: SensorService(),
      rfSignals: List.of(ble.detectedSignals),
      rfSdFiles: List.of(ble.fileList),
      rfAlerts: List.of(ble.interferenceAlerts),
    );
  }

  void _startAudit({required String format}) async {
    setState(() {
      _scanning = true;
      _status = "INICIALIZANDO...";
      _progress = 0.1;
    });

    try {
      // Recoger datos RF (scan automático si hay Evil Crow conectado)
      await _collectRfData((status) {
        if (mounted) {
          setState(() {
            _status = status;
            _progress += 0.05;
          });
        }
      });
      final Future<void> Function(Function(String)) runner =
          format == 'json'
              ? _reportService.generateAndShareJson
              : format == 'csv'
                  ? _reportService.generateAndShareCsv
                  : _reportService.generateAndShareReport;
      await runner((status) {
        if (!mounted) return;
        setState(() {
          _status = status;
          _progress += 0.15;
          if (_progress > 0.9) _progress = 0.9;
        });
      });
      if (!mounted) return;
      setState(() {
        _status = "AUDITORIA COMPLETADA";
        _progress = 1.0;
        _scanning = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("${format.toUpperCase()} generado y exportado"),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = "ERROR: $e";
          _scanning = false;
          _progress = 0.0;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
           const SizedBox(height: 20),
           const Icon(Icons.security, size: 80, color: AppTheme.primary),
           const SizedBox(height: 16),
           const Text(
             "THE AUDITOR",
             textAlign: TextAlign.center,
             style: TextStyle(fontFamily: 'JetBrains Mono', fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.textHigh)
           ),
           const Text(
             "EVIDENCIA DE SEGURIDAD UNIFICADA",
             textAlign: TextAlign.center,
             style: TextStyle(fontSize: 12, color: AppTheme.textDim, letterSpacing: 2)
           ),

           const SizedBox(height: 48),

           // Status Circle
           Center(
             child: Stack(
               alignment: Alignment.center,
               children: [
                 SizedBox(
                   width: 200, height: 200,
                   child: CircularProgressIndicator(
                     value: _scanning ? _progress : 0,
                     backgroundColor: AppTheme.secondary.withOpacity(0.3),
                     color: AppTheme.accent,
                     strokeWidth: 12,
                   ),
                 ),
                 Column(
                   mainAxisSize: MainAxisSize.min,
                   children: [
                      Icon(_scanning ? Icons.radar : Icons.verified_user_outlined, size: 48, color: _scanning ? AppTheme.accent : AppTheme.textDim),
                      const SizedBox(height: 12),
                      Text(
                        _scanning ? "${(_progress * 100).toInt()}%" : "IDLE",
                        style: const TextStyle(fontFamily: 'JetBrains Mono', fontSize: 24, fontWeight: FontWeight.bold)
                      ),
                   ],
                 )
               ],
             ),
           ),

           const SizedBox(height: 32),

           Container(
             padding: const EdgeInsets.all(16),
             decoration: BoxDecoration(
               color: Colors.black26,
               borderRadius: BorderRadius.circular(8),
               border: Border.all(color: AppTheme.primary.withOpacity(0.3))
             ),
             child: Text(
               _status,
               textAlign: TextAlign.center,
               style: const TextStyle(fontFamily: 'JetBrains Mono', color: AppTheme.primary)
             ),
           ),

           const SizedBox(height: 32),

           ElevatedButton(
             onPressed: _scanning ? null : () => _startAudit(format: 'pdf'),
             style: ElevatedButton.styleFrom(
               backgroundColor: AppTheme.primary,
               foregroundColor: Colors.black,
               padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
               textStyle: const TextStyle(fontFamily: 'JetBrains Mono', fontSize: 18, fontWeight: FontWeight.bold)
             ),
             child: Text(_scanning ? "AUDIT EN PROGRESO..." : "INICIAR AUDIT COMPLETO (PDF)"),
           ),

           const SizedBox(height: 12),

           Row(
             mainAxisAlignment: MainAxisAlignment.center,
             children: [
               OutlinedButton.icon(
                 onPressed: _scanning ? null : () => _startAudit(format: 'json'),
                 style: OutlinedButton.styleFrom(
                   foregroundColor: AppTheme.primary,
                   side: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
                 ),
                 icon: const Icon(Icons.data_object, size: 18),
                 label: const Text("JSON", style: TextStyle(fontFamily: 'JetBrains Mono')),
               ),
               const SizedBox(width: 12),
               OutlinedButton.icon(
                 onPressed: _scanning ? null : () => _startAudit(format: 'csv'),
                 style: OutlinedButton.styleFrom(
                   foregroundColor: AppTheme.primary,
                   side: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
                 ),
                 icon: const Icon(Icons.table_chart, size: 18),
                 label: const Text("CSV", style: TextStyle(fontFamily: 'JetBrains Mono')),
               ),
             ],
           ),

           const SizedBox(height: 16),
           const Text(
             "Reporte completo (PDF/JSON/CSV): WiFi, BLE, celular, LAN, sensores + RF (Evil Crow: señales y archivos SD).",
             textAlign: TextAlign.center,
             style: TextStyle(color: AppTheme.textDim, fontSize: 12)
           )
        ],
      ),
    );
  }
}