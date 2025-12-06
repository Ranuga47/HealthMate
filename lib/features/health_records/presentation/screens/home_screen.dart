import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:healthmate/features/health_records/provider/health_record_provider.dart';
import 'package:healthmate/features/health_records/presentation/screens/metric_entries_screen.dart';
import 'package:healthmate/features/health_records/presentation/screens/profile_screen.dart';
import 'package:healthmate/theme/app_theme_provider.dart';

enum SummaryPeriod { day, week, month }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SummaryPeriod _period = SummaryPeriod.day;

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthRecordProvider>(
      builder: (context, prov, _) {
        // basic loading UI
        if (prov.loading) {
          return Scaffold(
            appBar: AppBar(title: const Text('HealthMate')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final refDate = prov.currentReferenceDate;
        final df = DateFormat.yMMMd();
        final showAvg = _period != SummaryPeriod.day;

        // pick correct dataset for selected period
        Map<String, double> totals;
        Map<String, double> avgs;

        switch (_period) {
          case SummaryPeriod.day:
            totals = {
              'water': prov.todayTotals['water'] ?? 0,
              'steps': prov.todayTotals['steps'] ?? 0,
              'calories': prov.todayTotals['calories'] ?? 0,
            };
            avgs = totals;
            break;
          case SummaryPeriod.week:
            totals = prov.weeklyTotals;
            avgs = prov.weeklyAvg;
            break;
          case SummaryPeriod.month:
            totals = prov.monthlyTotals;
            avgs = prov.monthlyAvg;
            break;
        }

        // weight values
        final latestWeight = prov.latestWeightValue;
        final weightAvg = _period == SummaryPeriod.day
            ? null
            : (_period == SummaryPeriod.week
                  ? prov.weeklyAvg['weight']
                  : prov.monthlyAvg['weight']);

        final themeProv = context.read<AppThemeProvider>();
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            title: const Text('HealthMate'),
            centerTitle: true,
            actions: [
              // toggle theme
              IconButton(
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                onPressed: () => themeProv.toggle(),
              ),
              IconButton(
                icon: const Icon(Icons.person),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  );
                },
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // top summary card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade300,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Summary',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildPeriodChip(SummaryPeriod.day, 'Day'),
                          const SizedBox(width: 8),
                          _buildPeriodChip(SummaryPeriod.week, 'Week'),
                          const SizedBox(width: 8),
                          _buildPeriodChip(SummaryPeriod.month, 'Month'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'For: ${df.format(refDate)}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.calendar_today,
                              color: Colors.white,
                            ),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: refDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                await prov.changeReferenceDate(picked);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildSummaryRow(
                        'Calories burned',
                        totals['calories'] ?? 0,
                        avgs['calories'] ?? 0,
                        suffix: 'kcal',
                        showAvg: showAvg,
                      ),
                      _buildSummaryRow(
                        'Water intake',
                        totals['water'] ?? 0,
                        avgs['water'] ?? 0,
                        suffix: 'ml',
                        showAvg: showAvg,
                      ),
                      _buildSummaryRow(
                        'Steps walked',
                        totals['steps'] ?? 0,
                        avgs['steps'] ?? 0,
                        showAvg: showAvg,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Weight',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                latestWeight != null
                                    ? 'Latest: ${latestWeight.toStringAsFixed(2)} kg'
                                    : 'Latest: -',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                              if (showAvg)
                                Text(
                                  weightAvg != null
                                      ? 'Avg: ${weightAvg.toStringAsFixed(2)} kg'
                                      : 'Avg: -',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // metrics tiles
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    children: [
                      _buildMetricTile(
                        title: 'Calories burned',
                        color: Colors.redAccent,
                        icon: Icons.local_fire_department,
                        onTap: () {
                          _openMetricScreen(
                            context,
                            'calories',
                            'Calories burned',
                            Colors.redAccent,
                          );
                        },
                      ),
                      _buildMetricTile(
                        title: 'Water intake',
                        color: Colors.lightBlueAccent,
                        icon: Icons.water_drop,
                        onTap: () {
                          _openMetricScreen(
                            context,
                            'water',
                            'Water intake',
                            Colors.lightBlueAccent,
                          );
                        },
                      ),
                      _buildMetricTile(
                        title: 'Steps walked',
                        color: Colors.greenAccent,
                        icon: Icons.directions_walk,
                        onTap: () {
                          _openMetricScreen(
                            context,
                            'steps',
                            'Steps walked',
                            Colors.greenAccent,
                          );
                        },
                      ),
                      _buildMetricTile(
                        title: 'Weight',
                        color: Colors.grey,
                        icon: Icons.monitor_weight,
                        onTap: () {
                          _openMetricScreen(
                            context,
                            'weight',
                            'Weight',
                            Colors.grey,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // toggles day/week/month
  Widget _buildPeriodChip(SummaryPeriod period, String label) {
    final selected = _period == period;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      labelStyle: TextStyle(
        color: Colors.white,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      selectedColor: Colors.deepPurple.shade700,
      backgroundColor: Colors.deepPurple.shade200,
      side: BorderSide(color: Colors.white.withOpacity(0.7)),
      onSelected: (_) => setState(() => _period = period),
    );
  }

  // row showing total & optional average
  Widget _buildSummaryRow(
    String label,
    double total,
    double avg, {
    String suffix = '',
    required bool showAvg,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Total: ${total.toStringAsFixed(0)}$suffix',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              if (showAvg)
                Text(
                  'Avg: ${avg.toStringAsFixed(0)}$suffix',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // simple square tile widget
  Widget _buildMetricTile({
    required String title,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // open entry screen for that metric
  void _openMetricScreen(
    BuildContext context,
    String type,
    String title,
    Color color,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            MetricEntriesScreen(type: type, title: title, color: color),
      ),
    );
  }
}
