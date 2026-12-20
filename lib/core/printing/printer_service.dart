import 'dart:io';

import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:flutter/foundation.dart';

class PrintException implements Exception {
  const PrintException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PrinterService {
  PrinterService._();
  static final PrinterService instance = PrinterService._();

  bool _busy = false;
  String? _connectedMac;

  // Izin dicek ke package printer (sumber yang paling tahu). Dialog izin
  // hanya muncul kalau belum diberikan. Android 12+ yang butuh izin ini
  Future<bool> ensurePermission() async {
    if (!Platform.isAndroid) return true;
    if (await PrintBluetoothThermal.isPermissionBluetoothGranted) return true;

    await Permission.bluetoothConnect.request();
    return PrintBluetoothThermal.isPermissionBluetoothGranted;
  }

  Future<void> _ensureReady() async {
    if (!await ensurePermission()) {
      throw const PrintException(
        'Izin Bluetooth ditolak. Aktifkan di pengaturan aplikasi.',
      );
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const PrintException('Bluetooth belum menyala');
    }
  }

  /// Printer yang sudah dipasangkan di pengaturan Bluetooth HP
  Future<List<BluetoothInfo>> pairedPrinters() async {
    await _ensureReady();
    return PrintBluetoothThermal.pairedBluetooths;
  }

  Future<void> _connect(String mac) async {
    final ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
    if (!ok) {
      _connectedMac = null;
      throw const PrintException(
        'Tidak bisa terhubung ke printer. Pastikan printer menyala dan dekat.',
      );
    }
    _connectedMac = mac;
  }

  Future<void> print(List<int> bytes, {required String mac}) async {
    if (_busy) {
      throw const PrintException('Printer sedang dipakai, coba lagi sebentar');
    }
    _busy = true;

    try {
      await _ensureReady();

      final connected = await PrintBluetoothThermal.connectionStatus;
      debugPrint('PRINT: mac=$mac bytes=${bytes.length} connected=$connected');
      if (!connected || _connectedMac != mac) {
        if (connected) await PrintBluetoothThermal.disconnect;
        await _connect(mac);
      }

      var ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (!ok) {
        // Sambungan lama mungkin sudah putus: sambung ulang satu kali
        await PrintBluetoothThermal.disconnect;
        await _connect(mac);
        ok = await PrintBluetoothThermal.writeBytes(bytes);
      }
      if (!ok) throw const PrintException('Gagal mengirim data ke printer');
    } finally {
      _busy = false;
    }
  }

  Future<void> disconnect() async {
    _connectedMac = null;
    await PrintBluetoothThermal.disconnect;
  }
}
