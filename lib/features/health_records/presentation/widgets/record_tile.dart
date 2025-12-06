// lib/features/health_records/presentation/widgets/record_tile.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:healthmate/features/health_records/data/health_record_model.dart';

class RecordTile extends StatelessWidget {
  final HealthRecord record;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  const RecordTile({Key? key, required this.record, this.onTap, this.onDelete})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat.yMMMd().format(record.date);
    return ListTile(
      title: Text(dateStr),
      subtitle: Text(
        'Water: ${record.water} ml • Steps: ${record.steps} • Calories: ${record.calories}',
      ),
      onTap: onTap,
      trailing: IconButton(icon: const Icon(Icons.delete), onPressed: onDelete),
    );
  }
}
