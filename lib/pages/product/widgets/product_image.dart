import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/utils/image_storage.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.fileName,
    this.cacheWidth = 300,
  });

  final String? fileName;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    final placeholder = ColoredBox(
      color: colors.muted,
      child: Icon(LucideIcons.package, color: colors.mutedForeground),
    );

    final file = ImageStorage.instance.fileOf(fileName);
    if (file == null) return placeholder;

    return Image.file(
      file,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
