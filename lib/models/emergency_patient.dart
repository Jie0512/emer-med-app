class EmergencyPatient {
  const EmergencyPatient({required this.id, required this.name});

  final String id;
  final String name;
}

class EmergencyRecord {
  const EmergencyRecord({
    required this.timestamp,
    required this.title,
    required this.category,
  });

  final DateTime timestamp;
  final String title;
  final String category;
}
