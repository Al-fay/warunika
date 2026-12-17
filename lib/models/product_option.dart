class OptionChoice {
  const OptionChoice({
    required this.id,
    required this.name,
    this.extraPrice = 0,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final int extraPrice;
  final bool isDefault;

  OptionChoice copyWith({String? name, int? extraPrice, bool? isDefault}) {
    return OptionChoice(
      id: id,
      name: name ?? this.name,
      extraPrice: extraPrice ?? this.extraPrice,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory OptionChoice.fromMap(Map<String, Object?> map) {
    return OptionChoice(
      id: map['id'] as String,
      name: map['name'] as String,
      extraPrice: map['extra_price'] as int,
      isDefault: (map['is_default'] as int) == 1,
    );
  }

  Map<String, Object?> toMap({
    required String groupId,
    required int sortOrder,
  }) {
    return {
      'id': id,
      'group_id': groupId,
      'name': name,
      'extra_price': extraPrice,
      'is_default': isDefault ? 1 : 0,
      'sort_order': sortOrder,
    };
  }
}

class OptionGroup {
  const OptionGroup({
    required this.id,
    required this.name,
    this.isRequired = false,
    this.allowMultiple = false,
    this.choices = const [],
  });

  final String id;
  final String name;
  final bool isRequired;
  final bool allowMultiple;
  final List<OptionChoice> choices;

  OptionGroup copyWith({
    String? name,
    bool? isRequired,
    bool? allowMultiple,
    List<OptionChoice>? choices,
  }) {
    return OptionGroup(
      id: id,
      name: name ?? this.name,
      isRequired: isRequired ?? this.isRequired,
      allowMultiple: allowMultiple ?? this.allowMultiple,
      choices: choices ?? this.choices,
    );
  }

  factory OptionGroup.fromMap(
    Map<String, Object?> map,
    List<OptionChoice> choices,
  ) {
    return OptionGroup(
      id: map['id'] as String,
      name: map['name'] as String,
      isRequired: (map['is_required'] as int) == 1,
      allowMultiple: (map['allow_multiple'] as int) == 1,
      choices: choices,
    );
  }

  Map<String, Object?> toMap({
    required String productId,
    required int sortOrder,
  }) {
    return {
      'id': id,
      'product_id': productId,
      'name': name,
      'is_required': isRequired ? 1 : 0,
      'allow_multiple': allowMultiple ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  String? validate() {
    if (name.trim().isEmpty) return 'Nama grup wajib diisi';
    if (choices.isEmpty) return 'Grup "$name" butuh minimal satu pilihan';

    final names = <String>{};
    for (final c in choices) {
      final n = c.name.trim().toLowerCase();
      if (n.isEmpty) return 'Nama pilihan di "$name" tidak boleh kosong';
      if (!names.add(n)) return 'Pilihan "${c.name}" kembar di "$name"';
    }

    final defaults = choices.where((c) => c.isDefault).length;
    if (!allowMultiple && defaults > 1) {
      return 'Grup "$name" hanya boleh punya satu pilihan bawaan';
    }
    return null;
  }
}
