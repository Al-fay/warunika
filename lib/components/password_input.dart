import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class PasswordInput extends StatefulWidget {
  final TextEditingController? controller;
  final String placeholder;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  const PasswordInput({
    super.key,
    this.controller,
    this.placeholder = 'Password',
    this.validator,
    this.onChanged,
    this.enabled = true,
  });

  @override
  State<PasswordInput> createState() => _PasswordInputState();
}

class _PasswordInputState extends State<PasswordInput> {
  bool obscure = true;

  String? _defaultValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password wajib diisi.';
    }

    if (value.length < 8) {
      return 'Password minimal 8 karakter.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ShadInputFormField(
      controller: widget.controller,
      placeholder: Text(widget.placeholder),
      obscureText: obscure,
      validator: widget.validator ?? _defaultValidator,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      leading: const Icon(LucideIcons.lock),
      trailing: SizedBox.square(
        dimension: 24,
        child: OverflowBox(
          maxWidth: 28,
          maxHeight: 28,
          child: ShadIconButton.ghost(
            iconSize: 20,
            padding: const EdgeInsets.all(2),
            icon: Icon(obscure ? LucideIcons.eyeOff : LucideIcons.eye),
            onPressed: () {
              setState(() {
                obscure = !obscure;
              });
            },
          ),
        ),
      ),
    );
  }
}
