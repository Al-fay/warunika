import 'package:url_launcher/url_launcher.dart';

class WhatsAppException implements Exception {
  const WhatsAppException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract final class WhatsApp {
  static const maxChars = 2500;

  static String? normalizePhone(String input) {
    var d = input.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('0')) d = '62${d.substring(1)}';

    return RegExp(r'^[1-9]\d{7,14}$').hasMatch(d) ? d : null;
  }

  static Future<void> send(String text, {String? phone}) async {
    final message = text.length > maxChars
        ? '${text.substring(0, maxChars)}…'
        : text;

    final uri = Uri.parse(
      'https://wa.me/${phone ?? ''}?text=${Uri.encodeComponent(message)}',
    );

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) throw const WhatsAppException('WhatsApp tidak bisa dibuka');
    } on WhatsAppException {
      rethrow;
    } catch (_) {
      throw const WhatsAppException(
        'WhatsApp tidak bisa dibuka. Pastikan WhatsApp sudah terpasang.',
      );
    }
  }
}
