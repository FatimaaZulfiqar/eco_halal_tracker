import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/consumption_record.dart';
import '../models/consumption_report.dart';
import '../models/product_analysis.dart';
import '../services/app_data_controller.dart';
import '../theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.controller});

  final AppDataController controller;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.week;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: const Text(
          'Consumption Reports',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final report = widget.controller.report(_period);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<ReportPeriod>(
                segments: const [
                  ButtonSegment(
                    value: ReportPeriod.week,
                    label: Text('7 days'),
                    icon: Icon(Icons.view_week_outlined),
                  ),
                  ButtonSegment(
                    value: ReportPeriod.month,
                    label: Text('30 days'),
                    icon: Icon(Icons.calendar_month_outlined),
                  ),
                ],
                selected: {_period},
                onSelectionChanged: (values) {
                  setState(() => _period = values.first);
                },
                style: ButtonStyle(
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.black
                        : AppColors.white,
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.green
                        : AppColors.blueDark,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _ReportHeader(report: report),
              const SizedBox(height: 12),
              _ReportMetrics(report: report),
              const SizedBox(height: 12),
              _TrendCard(report: report),
              const SizedBox(height: 12),
              _ImprovementCard(report: report),
              const SizedBox(height: 12),
              _ConsumedProducts(report: report),
              const SizedBox(height: 12),
              const Text(
                'Report totals use the portion entered when each product was logged. Nutrition and carbon values depend on available product data and are estimates, not medical advice.',
                style: TextStyle(color: Colors.white60, height: 1.35),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportHeader extends StatelessWidget {
  const _ReportHeader({required this.report});

  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blueDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.period == ReportPeriod.week
                ? 'Weekly summary'
                : 'Monthly summary',
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${_date(report.start)} to ${_date(report.end)}',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Text(
            report.records.isEmpty
                ? 'No consumed products were logged in this period.'
                : '${report.records.length} consumed ${report.records.length == 1 ? 'product' : 'products'} logged.',
            style: const TextStyle(
              color: AppColors.green,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportMetrics extends StatelessWidget {
  const _ReportMetrics({required this.report});

  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: [
        _MetricCard(
          label: 'Sugar consumed',
          value: '${report.totalSugar.toStringAsFixed(1)} g',
          icon: Icons.cookie_outlined,
        ),
        _MetricCard(
          label: 'Saturated fat',
          value: '${report.totalSaturatedFat.toStringAsFixed(1)} g',
          icon: Icons.opacity_outlined,
        ),
        _MetricCard(
          label: 'Average health fit',
          value: '${report.averageHealthScore}/100',
          icon: Icons.favorite_outline,
        ),
        _MetricCard(
          label: 'Halal rate',
          value: '${report.halalRate}%',
          icon: Icons.verified_outlined,
        ),
        _MetricCard(
          label: 'Average eco score',
          value: '${report.averageEcoScore}/100',
          icon: Icons.eco_outlined,
        ),
        _MetricCard(
          label: 'Estimated CO2e',
          value: '${report.totalCarbon.toStringAsFixed(2)} kg',
          icon: Icons.cloud_outlined,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: AppColors.blue),
            Text(
              value,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
            Text(label, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.report});

  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    final values = report.dailyTotals.length > 7
        ? report.dailyTotals.sublist(report.dailyTotals.length - 7)
        : report.dailyTotals;
    final maxSugar = values.fold<double>(
      1,
      (current, value) => math.max(current, value.sugar),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent sugar trend',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sugar calculated from logged portions',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 130,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: values.map((value) {
                  final height = 8 + (value.sugar / maxSugar * 82);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            value.sugar.toStringAsFixed(0),
                            style: const TextStyle(fontSize: 10),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            height: height,
                            decoration: BoxDecoration(
                              color: value.sugar > 0
                                  ? AppColors.blue
                                  : const Color(0xFFE5E9E6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _weekday(value.date),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImprovementCard extends StatelessWidget {
  const _ImprovementCard({required this.report});

  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What could be better',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            ...report.improvements.map(
              (message) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.tips_and_updates_outlined,
                      color: AppColors.blue,
                    ),
                    const SizedBox(width: 9),
                    Expanded(child: Text(message)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsumedProducts extends StatelessWidget {
  const _ConsumedProducts({required this.report});

  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Consumed products',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (report.records.isEmpty)
              const Text('No products to show for this period.')
            else
              ...report.records.take(20).map(
                    (record) => _ProductRow(record: record),
                  ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.record});

  final ConsumptionRecord record;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(record.productName),
      subtitle: Text(
        '${_date(record.consumedAt)} • ${record.quantityGrams.toStringAsFixed(0)} g • ${record.sugarConsumed.toStringAsFixed(1)} g sugar',
      ),
      trailing: Icon(
        record.halalStatus == HalalStatus.halal
            ? Icons.verified
            : Icons.help_outline,
        color: record.halalStatus == HalalStatus.halal
            ? AppColors.greenDark
            : AppColors.warning,
      ),
    );
  }
}

String _date(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[value.month - 1]} ${value.day}, ${value.year}';
}

String _weekday(DateTime value) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[value.weekday - 1];
}
