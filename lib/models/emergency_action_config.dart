class EmergencyActionConfig {
  const EmergencyActionConfig({
    this.treatments = defaultTreatments,
    this.medications = defaultMedications,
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

  static const defaultOutcomes = ['恢復循環', '死亡'];

  final List<String> treatments;
  final List<String> medications;
  final List<String> outcomes;

  EmergencyActionConfig copyWith({
    List<String>? treatments,
    List<String>? medications,
    List<String>? outcomes,
  }) {
    return EmergencyActionConfig(
      treatments: List.unmodifiable(treatments ?? this.treatments),
      medications: List.unmodifiable(medications ?? this.medications),
      outcomes: List.unmodifiable(outcomes ?? this.outcomes),
    );
  }
}
