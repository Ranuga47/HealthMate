import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:healthmate/features/health_records/data/metric_entry_model.dart';
import 'package:healthmate/features/health_records/provider/health_record_provider.dart';

class MetricEntriesScreen extends StatefulWidget {
  final String type;
  final String title;
  final Color color;

  const MetricEntriesScreen({
    super.key,
    required this.type,
    required this.title,
    required this.color,
  });

  @override
  State<MetricEntriesScreen> createState() => _MetricEntriesScreenState();
}

class _MetricEntriesScreenState extends State<MetricEntriesScreen> {
  List<MetricEntry> _entries = [];
  DateTime? _filterDate;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  // Load entries from provider (optionally by date)
  Future<void> _loadEntries() async {
    setState(() => _loading = true);
    final prov = context.read<HealthRecordProvider>();
    _entries = await prov.entriesForType(widget.type, day: _filterDate);
    setState(() => _loading = false);
  }

  // Pick filter date for this metric
  Future<void> _pickDate() async {
    final initial = _filterDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _filterDate = picked);
      await _loadEntries();
    }
  }

  Future<void> _clearFilter() async {
    setState(() => _filterDate = null);
    await _loadEntries();
  }

  Future<void> _showAddDialog() async {
    await _showValueDialog();
  }

  Future<void> _showEditDialog(MetricEntry entry) async {
    await _showValueDialog(entry: entry);
  }

  // Dialog used for both add and edit
  Future<void> _showValueDialog({MetricEntry? entry}) async {
    final formKey = GlobalKey<FormState>();
    final ctrl = TextEditingController(
      text: entry == null ? '' : entry.value.toString(),
    );

    final isInteger = widget.type == 'steps' || widget.type == 'calories';

    final labelMap = {
      'water': 'Water (ml)',
      'steps': 'Steps',
      'calories': 'Calories',
      'weight': 'Weight (kg)',
    };
    final label = labelMap[widget.type] ?? 'Value';

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${entry == null ? 'Add' : 'Edit'} $label'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            keyboardType: TextInputType.numberWithOptions(decimal: !isInteger),
            decoration: InputDecoration(labelText: label),
            validator: (v) => (v == null || v.isEmpty) ? 'Enter a value' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              final raw = ctrl.text.trim();
              final val = double.tryParse(raw) ?? 0.0;
              final prov = context.read<HealthRecordProvider>();

              if (entry == null) {
                await prov.addMetric(widget.type, val, DateTime.now(), null);
              } else if (entry.id != null) {
                await prov.updateMetricValue(entry.id!, val);
              }

              if (mounted) {
                Navigator.pop(ctx);
                await _loadEntries();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // Confirm delete dialog
  Future<void> _confirmDelete(MetricEntry entry) async {
    if (entry.id == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete entry?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await context.read<HealthRecordProvider>().deleteMetric(entry.id!);
      await _loadEntries();
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd().add_jm();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _pickDate,
          ),
          if (_filterDate != null)
            IconButton(icon: const Icon(Icons.clear), onPressed: _clearFilter),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: widget.color,
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
          ? const Center(
              child: Text(
                'No entries yet.\nTap + to add.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              itemCount: _entries.length,
              itemBuilder: (ctx, i) {
                final e = _entries[i];

                final valueStr = widget.type == 'weight'
                    ? e.value.toStringAsFixed(2)
                    : e.value.toStringAsFixed(0);

                return ListTile(
                  title: Text(valueStr),
                  subtitle: Text(df.format(e.timestamp)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _showEditDialog(e),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(e),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
