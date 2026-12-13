const emergencyActionDefaultTextColor = 0xFF263238;
const emergencyActionDefaultBackgroundColor = 0xFFFFFFFF;

class TreatmentAction {
  const TreatmentAction({
    required this.name,
    this.recordTemplate = '',
    this.priority = 100,
    this.textColor = emergencyActionDefaultTextColor,
    this.backgroundColor = emergencyActionDefaultBackgroundColor,
  });

  factory TreatmentAction.fromJson(Map<String, dynamic> json) {
    return TreatmentAction(
      name: json['name'] as String,
      recordTemplate: json['recordTemplate'] as String? ?? '',
      priority: (json['priority'] as num?)?.toInt() ?? 100,
      textColor:
          (json['textColor'] as num?)?.toInt() ??
          emergencyActionDefaultTextColor,
      backgroundColor:
          (json['backgroundColor'] as num?)?.toInt() ??
          emergencyActionDefaultBackgroundColor,
    );
  }

  final String name;
  final String recordTemplate;
  final int priority;
  final int textColor;
  final int backgroundColor;

  Map<String, dynamic> toJson() => {
    'name': name,
    'recordTemplate': recordTemplate,
    'priority': priority,
    'textColor': textColor,
    'backgroundColor': backgroundColor,
  };

  TreatmentAction copyWith({
    String? name,
    String? recordTemplate,
    int? priority,
    int? textColor,
    int? backgroundColor,
  }) => TreatmentAction(
    name: name ?? this.name,
    recordTemplate: recordTemplate ?? this.recordTemplate,
    priority: priority ?? this.priority,
    textColor: textColor ?? this.textColor,
    backgroundColor: backgroundColor ?? this.backgroundColor,
  );

  @override
  bool operator ==(Object other) =>
      other is TreatmentAction &&
      other.name == name &&
      other.recordTemplate == recordTemplate &&
      other.priority == priority &&
      other.textColor == textColor &&
      other.backgroundColor == backgroundColor;

  @override
  int get hashCode =>
      Object.hash(name, recordTemplate, priority, textColor, backgroundColor);
}

class MedicationAction {
  const MedicationAction({
    required this.name,
    this.priority = 100,
    this.unit = 'amp',
    this.countdownEnabled = false,
    this.countdownSeconds = 180,
    this.textColor = emergencyActionDefaultTextColor,
    this.backgroundColor = emergencyActionDefaultBackgroundColor,
  });

  factory MedicationAction.fromJson(Map<String, dynamic> json) {
    final countdownSeconds =
        (json['countdownSeconds'] as num?)?.toInt() ?? 180;
    return MedicationAction(
      name: json['name'] as String,
      priority: (json['priority'] as num?)?.toInt() ?? 100,
      unit: json['unit'] as String? ?? 'amp',
      countdownEnabled: json['countdownEnabled'] as bool? ?? false,
      countdownSeconds: countdownSeconds > 0 ? countdownSeconds : 180,
      textColor:
          (json['textColor'] as num?)?.toInt() ??
          emergencyActionDefaultTextColor,
      backgroundColor:
          (json['backgroundColor'] as num?)?.toInt() ??
          emergencyActionDefaultBackgroundColor,
    );
  }

  final String name;
  final int priority;
  final String unit;
  final bool countdownEnabled;
  final int countdownSeconds;
  final int textColor;
  final int backgroundColor;

  Map<String, dynamic> toJson() => {
    'name': name,
    'priority': priority,
    'unit': unit,
    'countdownEnabled': countdownEnabled,
    'countdownSeconds': countdownSeconds,
    'textColor': textColor,
    'backgroundColor': backgroundColor,
  };

  MedicationAction copyWith({
    String? name,
    int? priority,
    String? unit,
    bool? countdownEnabled,
    int? countdownSeconds,
    int? textColor,
    int? backgroundColor,
  }) => MedicationAction(
    name: name ?? this.name,
    priority: priority ?? this.priority,
    unit: unit ?? this.unit,
    countdownEnabled: countdownEnabled ?? this.countdownEnabled,
    countdownSeconds: countdownSeconds ?? this.countdownSeconds,
    textColor: textColor ?? this.textColor,
    backgroundColor: backgroundColor ?? this.backgroundColor,
  );

  @override
  bool operator ==(Object other) =>
      other is MedicationAction &&
      other.name == name &&
      other.priority == priority &&
      other.unit == unit &&
      other.countdownEnabled == countdownEnabled &&
      other.countdownSeconds == countdownSeconds &&
      other.textColor == textColor &&
      other.backgroundColor == backgroundColor;

  @override
  int get hashCode => Object.hash(
    name,
    priority,
    unit,
    countdownEnabled,
    countdownSeconds,
    textColor,
    backgroundColor,
  );
}

class EmergencyActionConfig {
  const EmergencyActionConfig({
    this.treatmentActions = defaultTreatmentActions,
    this.medicationActions = defaultMedicationActions,
    this.outcomes = defaultOutcomes,
  });

  static const defaultTreatments = [
    '心外按壓',
    '同步電擊',
    '去顫電擊',
    'Endo',
    'IV Fluid',
    '抽痰 / 保持呼吸道',
    '鼻胃管',
    '導尿管',
    '中心靜脈導管',
    '追蹤 X-ray',
  ];

  static const defaultTreatmentActions = [
    TreatmentAction(name: '心外按壓'),
    TreatmentAction(name: '同步電擊'),
    TreatmentAction(name: '去顫電擊'),
    TreatmentAction(name: 'Endo'),
    TreatmentAction(name: 'IV Fluid'),
    TreatmentAction(name: '抽痰 / 保持呼吸道'),
    TreatmentAction(name: '鼻胃管'),
    TreatmentAction(name: '導尿管'),
    TreatmentAction(name: '中心靜脈導管'),
    TreatmentAction(name: '追蹤 X-ray'),
  ];

  static const defaultMedications = [
    'Epinephrine',
    '7% Sod. Bicarbonate',
    'Atropine',
    'Adenosine',
    'Amiodarone',
    '2% Xylocaine',
    'D50W',
    'CaCl2 / Glucose',
    'Lasix',
    'Solu-cortef',
  ];

  static const defaultMedicationActions = [
    MedicationAction(name: 'Epinephrine'),
    MedicationAction(name: '7% Sod. Bicarbonate'),
    MedicationAction(name: 'Atropine'),
    MedicationAction(name: 'Adenosine'),
    MedicationAction(name: 'Amiodarone'),
    MedicationAction(name: '2% Xylocaine'),
    MedicationAction(name: 'D50W'),
    MedicationAction(name: 'CaCl2 / Glucose'),
    MedicationAction(name: 'Lasix'),
    MedicationAction(name: 'Solu-cortef'),
  ];

  static const defaultOutcomes = ['恢復循環', '死亡'];

  final List<TreatmentAction> treatmentActions;
  final List<MedicationAction> medicationActions;
  final List<String> outcomes;

  List<String> get treatments =>
      treatmentActions.map((action) => action.name).toList(growable: false);

  List<String> get medications =>
      medicationActions.map((action) => action.name).toList(growable: false);

  List<TreatmentAction> get sortedTreatmentActions {
    final indexed = treatmentActions.indexed.toList();
    indexed.sort((left, right) {
      final priority = left.$2.priority.compareTo(right.$2.priority);
      return priority == 0 ? left.$1.compareTo(right.$1) : priority;
    });
    return indexed.map((entry) => entry.$2).toList(growable: false);
  }

  List<MedicationAction> get sortedMedicationActions {
    final indexed = medicationActions.indexed.toList();
    indexed.sort((left, right) {
      final priority = left.$2.priority.compareTo(right.$2.priority);
      return priority == 0 ? left.$1.compareTo(right.$1) : priority;
    });
    return indexed.map((entry) => entry.$2).toList(growable: false);
  }

  EmergencyActionConfig copyWith({
    List<String>? treatments,
    List<TreatmentAction>? treatmentActions,
    List<String>? medications,
    List<MedicationAction>? medicationActions,
    List<String>? outcomes,
  }) {
    final nextTreatments =
        treatmentActions ??
        (treatments == null
            ? this.treatmentActions
            : [
                for (final name in treatments)
                  this.treatmentActions.firstWhere(
                    (action) => action.name == name,
                    orElse: () => TreatmentAction(name: name),
                  ),
              ]);

    final nextMedications =
        medicationActions ??
        (medications == null
            ? this.medicationActions
            : [
                for (final name in medications)
                  this.medicationActions.firstWhere(
                    (action) => action.name == name,
                    orElse: () => MedicationAction(name: name),
                  ),
              ]);

    return EmergencyActionConfig(
      treatmentActions: List.unmodifiable(nextTreatments),
      medicationActions: List.unmodifiable(nextMedications),
      outcomes: List.unmodifiable(outcomes ?? this.outcomes),
    );
  }
}
