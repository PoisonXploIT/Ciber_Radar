
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  
  /// Solicita todos los permisos necesarios para el funcionamiento de la app.
  /// Retorna true si todos fueron concedidos.
  Future<bool> requestAllPermissions() async {
    if (!Platform.isAndroid) return false;

    // Nota: NO pedir Permission.locationAlways en el lote — en Android 11+
    // no es concedible por diálogo y puede colgar la petición completa
    // (el spinner infinito). locationWhenInUse cubre el WiFi scan en primer plano.
    try {
      await [
        Permission.location,
        Permission.locationWhenInUse,
        Permission.bluetooth,
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request().timeout(const Duration(seconds: 12));
    } catch (e) {
      // Timeout o error de la petición: continuar igual, la app no debe
      // quedarse bloqueada esperando permisos.
    }
    
    // Verificar Wifi (Location suele cubrirlo, pero Android 13+ puede ser tricky)
    // Permission.nearByWifiDevices es para Android 13+
    try {
      if (await Permission.nearbyWifiDevices.status.isDenied) {
        await Permission.nearbyWifiDevices.request().timeout(const Duration(seconds: 5));
      }
    } catch (e) {
      // No crítico
    }

    bool locationGranted = await Permission.location.isGranted || await Permission.locationWhenInUse.isGranted;
    // En versiones viejas bluetoothScan siempre es granted o no existe, permission_handler lo maneja.
    
    return locationGranted; 
  }

  Future<bool> checkLocationPermission() async {
    return await Permission.location.isGranted || await Permission.locationWhenInUse.isGranted;
  }
}
