import 'package:flutter/material.dart';
import 'package:healthmate/features/health_records/data/health_record_repository.dart';
import 'package:healthmate/features/health_records/data/metric_entry_model.dart';

// Handles app data + refresh logic
class HealthRecordProvider extends ChangeNotifier {
  final HealthRecordRepository _repo = HealthRecordRepository();

  bool loading = false;

  // Current day used for summaries
  DateTime referenceDate = DateTime.now();
  DateTime get currentReferenceDate => referenceDate;

  // Daily snapshot
  Map<String, double> todayTotals = {
    'water': 0.0,
    'steps': 0.0,
    'calories': 0.0,
  };

  // Week + month breakdowns
  Map<String, double> weeklyTotals = {};
  Map<String, double> weeklyAvg = {};
  Map<String, double> monthlyTotals = {};
  Map<String, double> monthlyAvg = {};

  double? latestWeightValue;
  List<MetricEntry> recentEntries = [];

  // Load data at startup
  HealthRecordProvider() {
    loadAll();
  }

  // Pull everything from DB
  Future<void> loadAll() async {
    loading = true;
    notifyListeners();

    referenceDate = DateTime.now();
    await _recomputeAll();

    loading = false;
    notifyListeners();
  }

  // Recalculate all summaries
  Future<void> _recomputeAll() async {
    await _computeTodayTotals(referenceDate);
    await _computeWeeklyStats(referenceDate);
    await _computeMonthlyStats(referenceDate);
    latestWeightValue = await _repo.latestWeight();
    recentEntries = await _repo.getEntries(limit: 100);
  }

  // Add new entry
  Future<void> addMetric(
    String type,
    double value,
    DateTime timestamp, [
    String? note,
  ]) async {
    await _repo.createMetric(
      MetricEntry(type: type, value: value, timestamp: timestamp, note: note),
    );
    await _onDataChanged();
  }

  // Edit value only
  Future<void> updateMetricValue(int id, double value) async {
    await _repo.updateMetricValue(id, value);
    await _onDataChanged();
  }

  // Remove entry
  Future<void> deleteMetric(int id) async {
    await _repo.deleteMetric(id);
    await _onDataChanged();
  }

  // Refresh state when DB changes
  Future<void> _onDataChanged() async {
    await _recomputeAll();
    notifyListeners();
  }

  // Change summary filter date
  Future<void> changeReferenceDate(DateTime newRef) async {
    referenceDate = DateTime(newRef.year, newRef.month, newRef.day);
    await _recomputeAll();
    notifyListeners();
  }

  // Compute today's totals
  Future<void> _computeTodayTotals(DateTime forDate) async {
    for (final t in ['water', 'steps', 'calories']) {
      todayTotals[t] = await _repo.sumForDay(t, forDate);
    }
  }

  // Compute 7-day stats
  Future<void> _computeWeeklyStats(DateTime reference) async {
    final end = DateTime(reference.year, reference.month, reference.day);
    final start = end.subtract(const Duration(days: 6));

    weeklyTotals = {};
    weeklyAvg = {};

    for (var t in ['water', 'steps', 'calories', 'weight']) {
      final daily = await _repo.dailySumsForRange(t, start, end);
      final double total = daily.isEmpty ? 0.0 : daily.reduce((a, b) => a + b);
      final double avg = daily.isEmpty ? 0.0 : total / daily.length;

      weeklyTotals[t] = total;
      weeklyAvg[t] = avg;
    }
  }

  // Compute month stats
  Future<void> _computeMonthlyStats(DateTime reference) async {
    final start = DateTime(reference.year, reference.month, 1);
    final end = DateTime(reference.year, reference.month + 1, 0);

    monthlyTotals = {};
    monthlyAvg = {};

    for (var t in ['water', 'steps', 'calories', 'weight']) {
      final daily = await _repo.dailySumsForRange(t, start, end);
      final double total = daily.isEmpty ? 0.0 : daily.reduce((a, b) => a + b);
      final double avg = daily.isEmpty ? 0.0 : total / daily.length;

      monthlyTotals[t] = total;
      monthlyAvg[t] = avg;
    }
  }

  // Load entries filtered by day or full list
  Future<List<MetricEntry>> entriesForType(String type, {DateTime? day}) async {
    if (day == null) return _repo.getEntries(type: type);

    final from = DateTime(day.year, day.month, day.day);
    final to = from
        .add(const Duration(days: 1))
        .subtract(const Duration(milliseconds: 1));

    return _repo.getEntries(type: type, from: from, to: to);
  }

  // Profile access
  Future<Map<String, dynamic>?> getProfile() async {
    return _repo.getProfile();
  }

  Future<void> upsertProfile(Map<String, dynamic> data) async {
    await _repo.upsertProfile(data);
  }
}
