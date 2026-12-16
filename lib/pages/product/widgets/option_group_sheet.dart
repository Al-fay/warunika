import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product_option.dart';

Future<OptionGroup?> showOptionGroupSheet(
  BuildContext context, {
  OptionGroup? initial,
}) {
  return showModalBottomSheet<OptionGroup>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _OptionGroupForm(initial: initial),
  );
}

class _OptionGroupForm extends StatefulWidget {
  const _OptionGroupForm({this.initial});

  final OptionGroup? initial;

  @override
  State<_OptionGroupForm> createState() => _OptionGroupFormState();
}

// class _OptionGroupFormState extends State<_OptionGroupForm> {
//   late final _name = TextEditingController(text: widget.initial?.name);
//   late bool _required = widget.initial?.isRequired ?? false;
//   late bool _multiple = widget.initial?.allowMultiple ?? false;

//   late final List<_ChoiceDraft> _choices = [
//     for (final c in widget.initial?.choices ?? const <OptionChoice>[])
//       _ChoiceDraft(
//         id: c.id,
//         label: c.name,
//         extra: c.extraPrice,
//         isDefault: c.isDefault,
//       ),
//   ];

//   // Baris yang sudah dihapus. Controllernya baru dibuang saat form ditutup,
//   // karena widget-nya masih ada di layar sampai frame berikutnya
//   final List<_ChoiceDraft> _removed = [];
//   String? _error;

//   @override
//   void initState() {
//     super.initState();
//     if (_choices.isEmpty) _choices.add(_ChoiceDraft());
//   }

//   @override
//   void dispose() {
//     _name.dispose();
//     for (final c in [..._choices, ..._removed]) {
//       c.dispose();
//     }
//     super.dispose();
//   }
// }
