import 'package:healthmate/core/db/app_database.dart';
import 'package:healthmate/features/health_records/data/health_record_model.dart'
    show HealthRecord; // legacy model if needed
import 'package:healthmate/features/health_records/data/metric_entry_model.dart';
import 'package:sqflite/sqflite.dart';

class HealthRecordRepository {
  final dbProvider = AppDatabase.instance;

  // Legacy table access (not used by new UI but kept)
  Future<HealthRecord> createLegacy(HealthRecord r) async {
    final db = await dbProvider.database;
    final id = await db.insert('health_records', r.toMap());
    r.id = id;
    return r;
  }

  Future<List<HealthRecord>> getAllLegacy() async {
    final db = await dbProvider.database;
    final rows = await db.query('health_records', orderBy: 'date DESC');
    return rows.map((r) => HealthRecord.fromMap(r)).toList();
  }

  // New metric_entries API

  Future<MetricEntry> createMetric(MetricEntry e) async {
    final db = await dbProvider.database;
    final id = await db.insert('metric_entries', e.toMap());
    e.id = id;
    return e;
  }

  Future<int> updateMetricValue(int id, double value) async {
    final db = await dbProvider.database;
    return db.update(
      'metric_entries',
      {'value': value},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteMetric(int id) async {
    final db = await dbProvider.database;
    return db.delete('metric_entries', where: 'id = ?', whereArgs: [id]);
  }

  // General fetch with optional filters
  Future<List<MetricEntry>> getEntries({
    String? type,
    DateTime? from,
    DateTime? to,
    int? limit,
    int? offset,
  }) async {
    final db = await dbProvider.database;
    final whereParts = <String>[];
    final args = <dynamic>[];

    if (type != null) {
      whereParts.add('type = ?');
      args.add(type);
    }
    if (from != null && to != null) {
      whereParts.add('timestamp BETWEEN ? AND ?');
      args.add(from.toIso8601String());
      args.add(to.toIso8601String());
    } else if (from != null) {
      whereParts.add('timestamp >= ?');
      args.add(from.toIso8601String());
    } else if (to != null) {
      whereParts.add('timestamp <= ?');
      args.add(to.toIso8601String());
    }

    final where = whereParts.isEmpty ? null : whereParts.join(' AND ');

    final rows = await db.query(
      'metric_entries',
      where: where,
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );

    return rows.map((r) => MetricEntry.fromMap(r)).toList();
  }

  // Sum for one metric in a single day
  Future<double> sumForDay(String type, DateTime day) async {
    final db = await dbProvider.database;
    final from = DateTime(day.year, day.month, day.day);
    final to = from
        .add(const Duration(days: 1))
        .subtract(const Duration(milliseconds: 1));

    final res = await db.rawQuery(
      'SELECT SUM(value) as total FROM metric_entries '
      'WHERE type = ? AND timestamp BETWEEN ? AND ?',
      [type, from.toIso8601String(), to.toIso8601String()],
    );

    final val = res.first['total'];
    if (val == null) return 0.0;
    return (val as num).toDouble();
  }

  // Daily sums for each day in [start, end]
  Future<List<double>> dailySumsForRange(
    String type,
    DateTime start,
    DateTime end,
  ) async {
    final db = await dbProvider.database;

    final rows = await db.rawQuery(
      'SELECT timestamp, value FROM metric_entries '
      'WHERE type = ? AND timestamp BETWEEN ? AND ? '
      'ORDER BY timestamp ASC',
      [type, start.toIso8601String(), end.toIso8601String()],
    );

    final Map<String, double> map = {};
    DateTime cursor = DateTime(start.year, start.month, start.day);
    final last = DateTime(end.year, end.month, end.day);

    // init all days to 0
    while (!cursor.isAfter(last)) {
      final key = '${cursor.year}-${cursor.month}-${cursor.day}';
      map[key] = 0.0;
      cursor = cursor.add(const Duration(days: 1));
    }

    // add values per day
    for (final r in rows) {
      final ts = DateTime.parse(r['timestamp'] as String);
      final key = '${ts.year}-${ts.month}-${ts.day}';
      final val = (r['value'] as num).toDouble();
      map[key] = (map[key] ?? 0.0) + val;
    }

    return map.values.toList();
  }

  Future<double?> latestWeight() async {
    final db = await dbProvider.database;
    final rows = await db.rawQuery(
      "SELECT value FROM metric_entries "
      "WHERE type = 'weight' "
      "ORDER BY timestamp DESC LIMIT 1",
    );
    if (rows.isEmpty) return null;
    return (rows.first['value'] as num).toDouble();
  }

  // Simple seeded data for first run
  Future<void> insertDummyMetricDataIfEmpty() async {
    final db = await dbProvider.database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM metric_entries'),
    );

    if (count != null && count > 0) return;

    final now = DateTime.now();

    for (int i = 0; i < 10; i++) {
      final d = now.subtract(Duration(days: i));

      await createMetric(
        MetricEntry(
          type: 'water',
          value: 500 + (i * 50).toDouble(),
          timestamp: d,
        ),
      );

      await createMetric(
        MetricEntry(type: 'steps', value: 4000 + i * 500, timestamp: d),
      );

      await createMetric(
        MetricEntry(type: 'calories', value: 250 + i * 10, timestamp: d),
      );

      if (i % 2 == 0) {
        await createMetric(
          MetricEntry(type: 'weight', value: 82.0 + i * 0.1, timestamp: d),
        );
      }
    }
  }

  // Profile (single row with id = 1)
  Future<Map<String, dynamic>?> getProfile() async {
    final db = await dbProvider.database;
    final rows = await db.query('profile', limit: 1);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<void> upsertProfile(Map<String, dynamic> data) async {
    final db = await dbProvider.database;
    final existing = await db.query('profile', limit: 1);

    if (existing.isEmpty) {
      final now = DateTime.now().toIso8601String();
      final payload = {
        'id': 1,
        'name': data['name'],
        'age': data['age'],
        'gender': data['gender'],
        'height_cm': data['height_cm'],
        'created_at': now,
      };
      await db.insert('profile', payload);
    } else {
      await db.update('profile', data, where: 'id = ?', whereArgs: [1]);
    }
  }
}
