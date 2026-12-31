import '../models/consumption_record.dart';
import '../models/consumption_report.dart';
import '../models/health_profile.dart';
import '../models/product_analysis.dart';

class ReportService {
  ConsumptionReport build({
    required List<ConsumptionRecord> records,
    required ReportPeriod period,
    required UserHealthRequirements requirements,
    DateTime? now,
  }) {
    final end = now ?? DateTime.now();
    final days = period == ReportPeriod.week ? 7 : 30;
    final start = DateTime(end.year, end.month, end.day)
        .subtract(Duration(days: days - 1));
    final inRange = records
        .where((record) => !record.consumedAt.isBefore(start))
        .toList()
      ..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));

    final totalSugar = _sum(inRange, (item) => item.sugarConsumed);
    final totalSaturatedFat =
        _sum(inRange, (item) => item.saturatedFatConsumed);
    final totalEnergy = _sum(inRange, (item) => item.energyConsumed);
    final totalCarbon = _sum(inRange, (item) => item.estimatedCarbonConsumed);

    return ConsumptionReport(
      period: period,
      start: start,
      end: end,
      records: inRange,
      totalSugar: totalSugar,
      totalSaturatedFat: totalSaturatedFat,
      totalEnergy: totalEnergy,
      totalCarbon: totalCarbon,
      averageHealthScore:
          _average(inRange, (item) => item.healthScore.toDouble()),
      averageEcoScore: _average(inRange, (item) => item.ecoScore.toDouble()),
      halalRate: _halalRate(inRange),
      dailyTotals: _dailyTotals(inRange, start, days),
      improvements: _improvements(inRange, requirements),
    );
  }

  List<String> _improvements(
    List<ConsumptionRecord> records,
    UserHealthRequirements requirements,
  ) {
    if (records.isEmpty) {
      return const [
        'Add consumed products from scan results to generate personalized feedback.',
      ];
    }

    final messages = <String>[];
    if (requirements.hasDiabetes) {
      final highSugar =
          records.where((record) => (record.sugarsPer100g ?? 0) > 22.5).length;
      if (highSugar > 0) {
        messages.add(
          '$highSugar logged ${highSugar == 1 ? 'product was' : 'products were'} high in sugar. Compare labels and choose lower-sugar alternatives more often.',
        );
      }
    }

    if (requirements.hasHighCholesterol) {
      final highSaturatedFat = records
          .where((record) => (record.saturatedFatPer100g ?? 0) > 5)
          .length;
      if (highSaturatedFat > 0) {
        messages.add(
          '$highSaturatedFat logged ${highSaturatedFat == 1 ? 'product was' : 'products were'} high in saturated fat. Choose lower-saturated-fat products where possible.',
        );
      }
    }

    if (requirements.managingWeight) {
      final energyDense = records
          .where((record) => (record.energyKcalPer100g ?? 0) > 400)
          .length;
      if (energyDense > 0) {
        messages.add(
          '$energyDense energy-dense ${energyDense == 1 ? 'product appears' : 'products appear'} in this report. Review portions and compare lower-energy options.',
        );
      }
    }

    final nonHalal = records
        .where((record) => record.halalStatus != HalalStatus.halal)
        .length;
    if (nonHalal > 0) {
      messages.add(
        '$nonHalal ${nonHalal == 1 ? 'entry needs' : 'entries need'} halal verification or replacement with a certified product.',
      );
    }

    final averageEco =
        _average(records, (record) => record.ecoScore.toDouble());
    if (averageEco < 70) {
      messages.add(
        'Your average eco score is $averageEco. Try products with more plant-based ingredients and a lower estimated footprint.',
      );
    }

    if (messages.isEmpty) {
      messages.add(
        'Your logged products did not trigger a major preference, halal, or eco warning. Keep comparing labels and logging portions.',
      );
    }
    return messages;
  }

  List<DailyConsumptionTotal> _dailyTotals(
    List<ConsumptionRecord> records,
    DateTime start,
    int days,
  ) {
    return List.generate(days, (index) {
      final date = start.add(Duration(days: index));
      final matches =
          records.where((record) => _sameDay(record.consumedAt, date));
      return DailyConsumptionTotal(
        date: date,
        items: matches.length,
        sugar: matches.fold(0, (sum, item) => sum + item.sugarConsumed),
        saturatedFat:
            matches.fold(0, (sum, item) => sum + item.saturatedFatConsumed),
      );
    });
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  double _sum(
    List<ConsumptionRecord> records,
    double Function(ConsumptionRecord) read,
  ) {
    return records.fold(0, (sum, item) => sum + read(item));
  }

  int _average(
    List<ConsumptionRecord> records,
    double Function(ConsumptionRecord) read,
  ) {
    if (records.isEmpty) return 0;
    return (records.fold<double>(0, (sum, item) => sum + read(item)) /
            records.length)
        .round();
  }

  int _halalRate(List<ConsumptionRecord> records) {
    if (records.isEmpty) return 0;
    final halal =
        records.where((item) => item.halalStatus == HalalStatus.halal).length;
    return (halal / records.length * 100).round();
  }
}
