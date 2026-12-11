import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final ScrollController _scrollController = ScrollController();
  late final ShadPopoverController _themeController = ShadPopoverController();

  final List<String> _items = List.generate(
    20,
    (index) => 'Produk #${index + 1}',
  );
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent * 0.85 &&
        !_isLoading) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));

    final moreItems = List.generate(
      15,
      (index) => 'Produk #${_items.length + index + 1}',
    );

    if (mounted) {
      setState(() {
        _items.addAll(moreItems);
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            SvgPicture.asset(
              'assets/cash.svg',
              width: 35,
              height: 35,
              semanticsLabel: 'Cash Logo',
            ),
            AppSpacing.mdH,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Warunika",
                  style: AppTypography.getText(
                    size: 24,
                    weight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
                Text(
                  "v1.0.0",
                  style: AppTypography.getText(
                    size: 11,
                    weight: FontWeight.normal,
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Tombol Theme Popover di samping notifikasi
          ShadPopover(
            controller: _themeController,
            popover: (context) => SizedBox(
              width: 160,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShadButton.ghost(
                    mainAxisAlignment: MainAxisAlignment.start,
                    leading: const Icon(Icons.light_mode_outlined, size: 16),
                    onPressed: () {
                      // Panggil fungsi ubah ke Light Mode dari app_theme.dart
                      _themeController.hide();
                    },
                    child: const Text('Light'),
                  ),
                  ShadButton.ghost(
                    mainAxisAlignment: MainAxisAlignment.start,
                    leading: const Icon(Icons.dark_mode_outlined, size: 16),
                    onPressed: () {
                      // Panggil fungsi ubah ke Dark Mode dari app_theme.dart
                      _themeController.hide();
                    },
                    child: const Text('Dark'),
                  ),
                  ShadButton.ghost(
                    mainAxisAlignment: MainAxisAlignment.start,
                    leading: const Icon(
                      Icons.settings_brightness_outlined,
                      size: 16,
                    ),
                    onPressed: () {
                      // Panggil fungsi ubah ke System Mode dari app_theme.dart
                      _themeController.hide();
                    },
                    child: const Text('System'),
                  ),
                ],
              ),
            ),
            child: IconButton(
              onPressed: _themeController.toggle,
              tooltip: 'Ubah Tema',
              icon: Icon(
                isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              ),
            ),
          ),
          AppSpacing.smH,
          IconButton(
            onPressed: () {
              // Aksi notifikasi
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
          AppSpacing.smH,
          IconButton(
            onPressed: () {
              // Aksi dashboard
            },
            icon: const Icon(Icons.space_dashboard_outlined),
          ),
          AppSpacing.smH,
          IconButton(
            onPressed: () {
              // Aksi profil
            },
            icon: const Icon(Icons.account_circle),
          ),
        ],
      ),
      body: Scrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        interactive: true,
        thickness: 8,
        radius: const Radius.circular(10),
        child: ListView.builder(
          controller: _scrollController,
          itemCount: _items.length + (_isLoading ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _items.length) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return ListTile(title: Text(_items[index]));
          },
        ),
      ),
    );
  }
}
