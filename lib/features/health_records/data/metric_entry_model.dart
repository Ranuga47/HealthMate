class MetricEntry {
  int? id;
  String type;
  double value;
  DateTime timestamp;
  String? note; // optional user note

  MetricEntry({
    this.id,
    required this.type,
    required this.value,
    required this.timestamp,
    this.note,
  });

  // Map for SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'value': value,
      'timestamp': timestamp.toIso8601String(),
      'note': note,
    };
  }

  // Restore from database row
  factory MetricEntry.fromMap(Map<String, dynamic> m) {
    return MetricEntry(
      id: m['id'] as int?,
      type: m['type'] as String,
      value: (m['value'] as num).toDouble(),
      timestamp: DateTime.parse(m['timestamp'] as String),
      note: m['note'] as String?,
    );
  }
}
