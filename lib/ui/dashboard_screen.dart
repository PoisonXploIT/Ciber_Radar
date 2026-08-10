import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/scanner_service.dart';
import '../services/location_service.dart';
import '../services/export_service.dart';
import '../rf/providers/ble_provider.dart';
import 'theme.dart';

/// Dashboard profesional — "Estación de vigilancia".
/// KPIs grandes, estado del escaneo, semántica de colores para estados.
class DashboardScreen extends StatefulWidget {
  final ScannerService scannerService;
  final LocationService locationService;

  const DashboardScreen({super.key, required this.scannerService, required this.locationService});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _wifiCount = 0;
  int _bleCount = 0;
  String _gpsAccuracy = "—";
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    widget.scannerService.wifiCountStream.listen((count) {
      if (mounted) setState(() => _wifiCount = count);
    });
    widget.scannerService.bleCountStream.listen((count) {
      if (mounted) setState(() => _bleCount = count);
    });
    widget.locationService.positionStream.listen((position) {
      if (mounted) {
        setState(() => _gpsAccuracy = "${position.accuracy.toStringAsFixed(1)} m");
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _toggleScan() async {
    setState(() => _scanning = !_scanning);
    if (_scanning) {
      await widget.scannerService.startWifiScan();
      await widget.scannerService.startBleScan();
    } else {
      await widget.scannerService.stopBleScan();
      widget.scannerService.stopWifiScan();
    }
  }

  void _exportData() async {
    final exportService = ExportService();
    String? path = await exportService.exportSession(
      widget.scannerService.sessionWifiList,
      widget.scannerService.sessionBleList,
    );
    if (mounted && path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Exportado: $path")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Datos RF del Evil Crow (opcional — si está conectado)
    final ble = context.watch<BleProvider>();
    final rfConnected = ble.isConnected;
    final rfSignalCount = ble.detectedSignals.length;
    final vulnerableCount =
        widget.scannerService.sessionWifiList.where((e) => e.isVulnerable).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("ESTACIÓN DE VIGILANCIA"),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: "Exportar sesión",
            onPressed: _exportData,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Estado del vigilante ──
          _StatusBanner(scanning: _scanning),
          const SizedBox(height: 16),

          // ── KPIs ──
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  icon: Icons.wifi,
                  label: "Redes WiFi",
                  value: "$_wifiCount",
                  accent: _wifiCount > 0 ? AppTheme.primary : AppTheme.textDim,
                  extra: vulnerableCount > 0 ? "$vulnerableCount vulnerables" : null,
                  extraColor: vulnerableCount > 0 ? AppTheme.accent : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiCard(
                  icon: Icons.bluetooth,
                  label: "BLE",
                  value: "$_bleCount",
                  accent: _bleCount > 0 ? AppTheme.primary : AppTheme.textDim,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  icon: Icons.radar,
                  label: "RF (Evil Crow)",
                  value: rfConnected ? "$rfSignalCount" : "—",
                  accent: rfConnected ? AppTheme.success : AppTheme.textDim,
                  extra: rfConnected ? "conectado" : "no conectado",
                  extraColor: rfConnected ? AppTheme.success : AppTheme.textDim,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiCard(
                  icon: Icons.gps_fixed,
                  label: "Precisión GPS",
                  value: _gpsAccuracy,
                  accent: AppTheme.textHigh,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Acciones ──
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _toggleScan,
                  icon: Icon(_scanning ? Icons.pause : Icons.play_arrow),
                  label: Text(_scanning ? "DETENER VIGILANCIA" : "INICIAR VIGILANCIA"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _scanning ? AppTheme.accent : AppTheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ── Nota de transparencia técnica ──
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.textMedium, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Vigilancia pasiva: WiFi (limitado por Android a ~4 scans/2min) · "
                      "BLE · RF sub-GHz. Sin monitor mode ni captura de paquetes sin root.",
                      style: TextStyle(color: AppTheme.textMedium, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final bool scanning;
  const _StatusBanner({required this.scanning});

  @override
  Widget build(BuildContext context) {
    final color = scanning ? AppTheme.success : AppTheme.textDim;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scanning ? const Color(0xFF0B1F14) : const Color(0xFF161D24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scanning ? AppTheme.success.withValues(alpha: 0.4) : const Color(0xFF243040)),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 10),
          Text(
            scanning ? "VIGILANCIA ACTIVA — capturando espectro" : "VIGILANCIA EN PAUSA",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final String? extra;
  final Color? extraColor;

  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    this.extra,
    this.extraColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(color: AppTheme.textMedium, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: AppTheme.textHigh,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (extra != null) ...[
              const SizedBox(height: 2),
              Text(
                extra!,
                style: TextStyle(color: extraColor ?? AppTheme.textDim, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
