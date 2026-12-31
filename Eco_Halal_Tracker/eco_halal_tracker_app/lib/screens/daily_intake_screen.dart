import 'package:flutter/material.dart';

import '../models/consumption_record.dart';
import '../services/app_data_controller.dart';
import '../theme/app_theme.dart';

class DailyIntakeScreen extends StatelessWidget {
  const DailyIntakeScreen({super.key, required this.controller});

  final AppDataController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: const Text(
          'Daily Log',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final today = controller.records
              .where((record) => _isToday(record.consumedAt))
              .toList();
          final sugar = today.fold<double>(
            0,
            (sum, record) => sum + record.sugarConsumed,
          );
          final saturatedFat = today.fold<double>(
            0,
            (sum, record) => sum + record.saturatedFatConsumed,
          );
          final carbon = today.fold<double>(
            0,
            (sum, record) => sum + record.estimatedCarbonConsumed,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Today',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Products are added here from their scan result.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              _SummaryGrid(
                itemCount: today.length,
                sugar: sugar,
                saturatedFat: saturatedFat,
                carbon: carbon,
              ),
              if (controller.notice != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.notice!,
                  style: const TextStyle(color: AppColors.warning),
                ),
              ],
              const SizedBox(height: 16),
              if (controller.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (today.isEmpty)
                const _EmptyLog()
              else
                ...today.map((record) => _ConsumptionCard(record: record)),
            ],
          );
        },
      ),
    );
  }

  bool _isToday(DateTime value) {
    final now = DateTime.now();
    return value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.itemCount,
    required this.sugar,
    required this.saturatedFat,
    required this.carbon,
  });

  final int itemCount;
  final double sugar;
  final double saturatedFat;
  final double carbon;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.65,
      children: [
        _Metric(label: 'Products', value: '$itemCount'),
        _Metric(label: 'Sugar', value: '${sugar.toStringAsFixed(1)} g'),
        _Metric(
          label: 'Saturated fat',
          value: '${saturatedFat.toStringAsFixed(1)} g',
        ),
        _Metric(
            label: 'Estimated CO2e', value: '${carbon.toStringAsFixed(2)} kg'),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsumptionCard extends StatelessWidget {
  const _ConsumptionCard({required this.record});

  final ConsumptionRecord record;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.green.withValues(alpha: 0.2),
          child: const Icon(Icons.lunch_dining, color: AppColors.blueDark),
        ),
        title: Text(
          record.productName,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${record.quantityGrams.toStringAsFixed(0)} g • '
          '${record.sugarConsumed.toStringAsFixed(1)} g sugar • '
          '${record.saturatedFatConsumed.toStringAsFixed(1)} g saturated fat',
        ),
        trailing: Text(
          _time(record.consumedAt),
          style: const TextStyle(color: Colors.black54),
        ),
      ),
    );
  }

  String _time(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${value.hour >= 12 ? 'PM' : 'AM'}';
  }
}

class _EmptyLog extends StatelessWidget {
  const _EmptyLog();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(Icons.no_food_outlined, size: 42),
            SizedBox(height: 10),
            Text(
              'No products logged today. Scan a product on Home, review it, then add the portion you consumed.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
