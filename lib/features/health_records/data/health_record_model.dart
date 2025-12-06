class HealthRecord {
  int? id;
  DateTime date;
  int steps;
  int calories;
  int water; // ml

  HealthRecord({
    this.id,
    required this.date,
    required this.steps,
    required this.calories,
    required this.water,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'steps': steps,
      'calories': calories,
      'water': water,
    };
  }

  factory HealthRecord.fromMap(Map<String, dynamic> m) => HealthRecord(
    id: m['id'] as int?,
    date: DateTime.parse(m['date'] as String),
    steps: m['steps'] as int,
    calories: m['calories'] as int,
    water: m['water'] as int,
  );
}
