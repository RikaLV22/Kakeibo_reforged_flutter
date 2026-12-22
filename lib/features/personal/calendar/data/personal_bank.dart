class PersonalBank {
  const PersonalBank({required this.id, required this.name, this.code});

  final int id;
  final String name;
  final String? code;

  factory PersonalBank.fromJson(Map<String, dynamic> json) {
    final id = _bankToInt(json['id']);

    if (id == null) {
      throw const FormatException('銀行IDを読み取れません。');
    }

    return PersonalBank(
      id: id,
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString(),
    );
  }
}

int? _bankToInt(dynamic value) {
  if (value == null) return null;

  if (value is int) return value;

  return int.tryParse(value.toString());
}
