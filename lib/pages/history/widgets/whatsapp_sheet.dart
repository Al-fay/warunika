import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/share/whatsapp.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

Future<void> showWhatsAppSheet(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _WhatsAppSheet(title: title, message: message),
  );
}

class _WhatsAppSheet extends StatefulWidget {
  const _WhatsAppSheet({required this.title, required this.message});

  final String title;
  final String message;

  @override
  State<_WhatsAppSheet> createState() => _WhatsAppSheetState();
}

class _WhatsAppSheetState extends State<_WhatsAppSheet> {
  final _phone = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final raw = _phone.text.trim();
    String? phone;

    if (raw.isNotEmpty) {
      phone = WhatsApp.normalizePhone(raw);
      if (phone == null) {
        setState(() => _error = 'Nomor tidak valid. Contoh: 0812-3456-7890');
        return;
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await WhatsApp.send(widget.message, phone: phone);
      if (mounted) Navigator.pop(context);
    } on WhatsAppException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.message));
    if (!mounted) return;
    ShadToaster.of(context).show(const ShadToast(title: Text('Teks disalin')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.md,
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.muted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: Text(
                  widget.message,
                  style: AppTypography.getText(
                    size: 12,
                    color: colors.foreground,
                  ),
                ),
              ),
            ),
            AppSpacing.md,
            Text(
              'Nomor WhatsApp (opsional)',
              style: AppTypography.getText(
                size: 13,
                weight: AppTypography.semibold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.sm,
            ShadInput(
              controller: _phone,
              placeholder: const Text('0812-3456-7890'),
              leading: const Icon(LucideIcons.phone, size: 18),
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]')),
                LengthLimitingTextInputFormatter(20),
              ],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            AppSpacing.xs,
            Text(
              'Kosongkan untuk memilih kontak di WhatsApp. Nomor tidak disimpan.',
              style: AppTypography.getText(
                size: 12,
                color: colors.mutedForeground,
              ),
            ),
            if (_error != null) ...[
              AppSpacing.sm,
              Text(
                _error!,
                style: AppTypography.getText(
                  size: 12,
                  color: colors.destructive,
                ),
              ),
            ],
            AppSpacing.lg,
            ShadButton.secondary(
              height: 48,
              enabled: !_busy,
              leading: const Icon(LucideIcons.send, size: 18),
              onPressed: _send,
              child: Text(_busy ? 'Membuka WhatsApp...' : 'Kirim via WhatsApp'),
            ),
            AppSpacing.sm,
            ShadButton.ghost(
              height: 44,
              leading: const Icon(LucideIcons.copy, size: 18),
              onPressed: _copy,
              child: const Text('Salin teks'),
            ),
          ],
        ),
      ),
    );
  }
}
