import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/printing/esc_pos.dart';
import 'package:warunika/core/printing/printer_service.dart';
import 'package:warunika/core/printing/receipt_builder.dart';
import 'package:warunika/models/sale.dart';

class ReceiptService {
  final _settingsRepo = SettingsRepository();

  Future<void> printSale(Sale sale) async {
    final settings = await _settingsRepo.getReceiptSettings();
    final store = await _settingsRepo.getStoreProfile();
    final mac = settings.printerMac;

    if (mac == null) {
      throw const PrintException(
        'Printer belum dipilih. Atur di Pengaturan > Printer & Struk Belanja.',
      );
    }

    final bytes = EscPos.encode(ReceiptBuilder.build(sale, settings, store));
    await PrinterService.instance.print(bytes, mac: mac);
  }
}
