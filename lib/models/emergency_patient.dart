class EmergencyPatient {
  const EmergencyPatient({
    required this.id,
    required this.name,
    required this.barcode,
  });

  factory EmergencyPatient.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final barcode = json['barcode'];
    if (id == null || (name != null && name is! String) || barcode is! String) {
      throw const FormatException(
        'Patient response must include id and barcode',
      );
    }
    return EmergencyPatient(
      id: id.toString(),
      name: name as String? ?? '',
      barcode: barcode,
    );
  }

  final String id;
  final String name;
  final String barcode;

  int? get serverId => int.tryParse(id);

  String get displayName => name.trim().isEmpty ? '待補姓名（$barcode）' : name;

  Map<String, dynamic> toJson() => {
    'name': name.trim().isEmpty ? null : name.trim(),
    'barcode': barcode,
  };
}

class EmergencyRecord {
  const EmergencyRecord({
    required this.timestamp,
    required this.title,
    required this.category,
    this.serverId,
    this.dosage,
    this.dosageUnit = 'amp',
  });

  final DateTime timestamp;
  final String title;
  final String category;
  final int? serverId;
  final double? dosage;
  final String dosageUnit;
}
