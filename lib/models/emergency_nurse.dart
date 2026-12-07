class EmergencyNurse {
  const EmergencyNurse({
    required this.id,
    required this.barcode,
    this.name = '',
  });

  factory EmergencyNurse.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final barcode = json['barcode'];
    final name = json['name'];
    if (id is! num || barcode is! String || (name != null && name is! String)) {
      throw const FormatException('Nurse response must include id and barcode');
    }
    return EmergencyNurse(
      id: id.toInt(),
      barcode: barcode,
      name: name as String? ?? '',
    );
  }

  final int id;
  final String barcode;
  final String name;

  String get displayName => name.trim().isEmpty ? '姓名待補登' : name;
}
