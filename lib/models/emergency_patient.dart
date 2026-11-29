class EmergencyPatient {
  const EmergencyPatient({required this.id, required this.name, this.barcode});

  factory EmergencyPatient.fromJson(Map<String, dynamic> json) {
    return EmergencyPatient(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      barcode: json['barcode'] as String?,
    );
  }

  final String id;
  final String name;
  final String? barcode;

  int? get serverId => int.tryParse(id);

  Map<String, dynamic> toJson() => {'name': name, 'barcode': barcode};
}

class EmergencyRecord {
  const EmergencyRecord({
    required this.timestamp,
    required this.title,
    required this.category,
    this.serverId,
  });

  final DateTime timestamp;
  final String title;
  final String category;
  final int? serverId;
}
