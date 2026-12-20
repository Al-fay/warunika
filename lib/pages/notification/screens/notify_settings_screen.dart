import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/notifications/local_notifier.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/notify_settings.dart';

class NotifySettingsScreen extends StatefulWidget {
  const NotifySettingsScreen({super.key});

  @override
  State<NotifySettingsScreen> createState() => _NotifySettingsScreenState();
}

class _NotifySettingsScreenState extends State<NotifySettingsScreen> {
  final _repo = SettingsRepository();
  NotifySettings _s = const NotifySettings();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await _repo.getNotifySettings();
      if (!mounted) return;
      setState(() {
        _s = s;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));
    ShadToaster.of(context).show(toast);
  }

  Future<void> _save(NotifySettings next) async {
    try {
      await _repo.saveNotifySettings(next);
      if (mounted) setState(() => _s = next);
    } catch (_) {
      if (mounted) _toast('Terjadi kesalahan', 'Gagal menyimpan', error: true);
    }
  }

  // Izin diminta saat fitur dinyalakan, bukan saat aplikasi dibuka
  Future<bool> _allow() async {
    final ok = await LocalNotifier.instance.requestPermission();
    if (!ok && mounted) {
      _toast(
        'Izin notifikasi belum diberikan',
        'Aktifkan notifikasi untuk aplikasi ini di pengaturan HP',
        error: true,
      );
    }
    return ok;
  }

  Future<void> _toggleSystem(bool on) async {
    if (on && !await _allow()) return;
    await _save(_s.copyWith(system: on));
  }

  Future<void> _toggleReminder(bool on) async {
    if (on && !await _allow()) return;
    await _save(_s.copyWith(reminder: on));
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _s.reminderHour, minute: _s.reminderMinute),
    );
    if (t == null) return;
    await _save(_s.copyWith(reminderHour: t.hour, reminderMinute: t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Pengaturan Notifikasi',
          style: AppTypography.getText(
            size: 17,
            weight: AppTypography.bold,
            color: colors.foreground,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _card([
                  ShadSwitch(
                    value: _s.system,
                    onChanged: _toggleSystem,
                    label: const Text('Tampilkan di bilah status'),
                    sublabel: const Text(
                      'Stok menipis, stok habis, transaksi dibatalkan, dan struk gagal dicetak',
                    ),
                  ),
                ]),
                AppSpacing.md,
                _card([
                  ShadSwitch(
                    value: _s.reminder,
                    onChanged: _toggleReminder,
                    label: const Text('Pengingat tutup kasir'),
                    sublabel: const Text(
                      'Muncul setiap hari, walau aplikasi tertutup',
                    ),
                  ),
                  AppSpacing.sm,
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      enabled: _s.reminder,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Jam pengingat'),
                      trailing: Text(
                        _s.timeLabel,
                        style: AppTypography.getText(
                          size: 15,
                          weight: AppTypography.bold,
                          color: _s.reminder
                              ? colors.primary
                              : colors.mutedForeground,
                        ),
                      ),
                      onTap: _s.reminder ? _pickTime : null,
                    ),
                  ),
                ]),
                AppSpacing.md,
                ShadButton.outline(
                  leading: const Icon(LucideIcons.bell, size: 18),
                  onPressed: LocalNotifier.instance.showTest,
                  child: const Text('Kirim Tes Notifikasi'),
                ),
              ],
            ),
    );
  }

  Widget _card(List<Widget> children) {
    final colors = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
