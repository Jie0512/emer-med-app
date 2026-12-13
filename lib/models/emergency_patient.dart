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
    if (id == null ||
        (name != null && name is! String) ||
        (barcode != null && barcode is! String)) {
      throw const FormatException(
        'Patient response must include an id and valid name/barcode fields',
      );
    }
    return EmergencyPatient(
      id: id.toString(),
      name: name as String? ?? '',
      barcode: barcode as String?,
    );
  }

  final String id;
  final String name;
  final String? barcode;

  int? get serverId => int.tryParse(id);

  String get displayName {
    if (name.trim().isNotEmpty) return name;
    final patientBarcode = barcode?.trim();
    return patientBarcode == null || patientBarcode.isEmpty
        ? '未命名病人'
        : '待補姓名（$patientBarcode）';
  }

  Map<String, dynamic> toJson() {
    final normalizedBarcode = barcode?.trim();
    return {
      'name': name.trim().isEmpty ? null : name.trim(),
      'barcode': normalizedBarcode == null || normalizedBarcode.isEmpty
          ? null
          : normalizedBarcode,
    };
  }
}

class EmergencyEpisode {
  const EmergencyEpisode({
    required this.id,
    required this.startTime,
    this.endTime,
    this.outcome,
    this.isStop,
  });

  factory EmergencyEpisode.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final startTime = json['startTime'];
    final endTime = json['endTime'];
    final outcome = json['outcome'];
    final isStop = json['isStop'];
    if (id is! num ||
        (startTime != null && startTime is! String) ||
        (endTime != null && endTime is! String) ||
        (outcome != null && outcome is! String) ||
        (isStop != null && isStop is! num)) {
      throw const FormatException('Emergency episode response is invalid');
    }
    return EmergencyEpisode(
      id: id.toInt(),
      startTime: DateTime.tryParse(startTime as String? ?? ''),
      endTime: DateTime.tryParse(endTime as String? ?? ''),
      outcome: outcome as String?,
      isStop: (isStop as num?)?.toInt(),
    );
  }

  final int id;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? outcome;
  final int? isStop;

  bool get isActive => endTime == null && isStop != 1;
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
