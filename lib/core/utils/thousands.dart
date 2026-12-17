String formatThousands(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);

String formatThousandsOrEmpty(int? value) =>
    value == null ? '' : formatThousands(value);

int? parseThousands(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'\D'), ''));
