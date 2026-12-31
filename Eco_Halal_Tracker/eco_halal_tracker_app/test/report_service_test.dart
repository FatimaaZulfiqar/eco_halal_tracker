import 'package:eco_halal_tracker_app/models/consumption_record.dart';
import 'package:eco_halal_tracker_app/models/consumption_report.dart';
import 'package:eco_halal_tracker_app/models/health_profile.dart';
import 'package:eco_halal_tracker_app/models/product_analysis.dart';
import 'package:eco_halal_tracker_app/services/report_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a weekly report from logged portions', () {
    final now = DateTime(2026, 10, 2, 12);
    final records = [
      _record(
        id: '1',
        date: now.subtract(const Duration(days: 1)),
        quantity: 50,
        sugar: 40,
        saturatedFat: 8,
        status: HalalStatus.halal,
      ),
      _record(
        id: '2',
        date: now.subtract(const Duration(days: 10)),
        quantity: 100,
        sugar: 2,
        saturatedFat: 1,
        status: HalalStatus.halal,
      ),
    ];

    final report = ReportService().build(
      records: records,
      period: ReportPeriod.week,
      requirements: const UserHealthRequirements(
        hasDiabetes: true,
        hasHighCholesterol: true,
      ),
      now: now,
    );

    expect(report.records, hasLength(1));
    expect(report.totalSugar, 20);
    expect(report.totalSaturatedFat, 4);
    expect(report.halalRate, 100);
    expect(report.dailyTotals, hasLength(7));
    expect(report.improvements.join(' '), contains('high in sugar'));
  });
}

ConsumptionRecord _record({
  required String id,
  required DateTime date,
  required double quantity,
  required double sugar,
  required double saturatedFat,
  required HalalStatus status,
}) {
  return ConsumptionRecord(
    id: id,
    consumedAt: date,
    quantityGrams: quantity,
    productName: 'Product $id',
    brand: 'Example',
    barcode: id,
    halalStatus: status,
    halalConfidence: 90,
    healthScore: 60,
    ecoScore: 80,
    estimatedCarbonPerKg: 2,
    sugarsPer100g: sugar,
    saturatedFatPer100g: saturatedFat,
    energyKcalPer100g: 300,
  );
}
