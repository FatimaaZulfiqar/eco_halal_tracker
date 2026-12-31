import 'consumption_record.dart';

enum ReportPeriod { week, month }

class DailyConsumptionTotal {
  const DailyConsumptionTotal({
    required this.date,
    required this.items,
    required this.sugar,
    required this.saturatedFat,
  });

  final DateTime date;
  final int items;
  final double sugar;
  final double saturatedFat;
}

class ConsumptionReport {
  const ConsumptionReport({
    required this.period,
    required this.start,
    required this.end,
    required this.records,
    required this.totalSugar,
    required this.totalSaturatedFat,
    required this.totalEnergy,
    required this.totalCarbon,
    required this.averageHealthScore,
    required this.averageEcoScore,
    required this.halalRate,
    required this.dailyTotals,
    required this.improvements,
  });

  final ReportPeriod period;
  final DateTime start;
  final DateTime end;
  final List<ConsumptionRecord> records;
  final double totalSugar;
  final double totalSaturatedFat;
  final double totalEnergy;
  final double totalCarbon;
  final int averageHealthScore;
  final int averageEcoScore;
  final int halalRate;
  final List<DailyConsumptionTotal> dailyTotals;
  final List<String> improvements;
}
