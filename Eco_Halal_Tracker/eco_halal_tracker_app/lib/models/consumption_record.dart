import 'package:cloud_firestore/cloud_firestore.dart';

import 'product_analysis.dart';

class ConsumptionRecord {
  const ConsumptionRecord({
    required this.id,
    required this.consumedAt,
    required this.quantityGrams,
    required this.productName,
    required this.brand,
    required this.barcode,
    required this.halalStatus,
    required this.halalConfidence,
    required this.healthScore,
    required this.ecoScore,
    required this.estimatedCarbonPerKg,
    required this.sugarsPer100g,
    required this.saturatedFatPer100g,
    required this.energyKcalPer100g,
  });

  final String id;
  final DateTime consumedAt;
  final double quantityGrams;
  final String productName;
  final String brand;
  final String barcode;
  final HalalStatus halalStatus;
  final int halalConfidence;
  final int healthScore;
  final int ecoScore;
  final double estimatedCarbonPerKg;
  final double? sugarsPer100g;
  final double? saturatedFatPer100g;
  final double? energyKcalPer100g;

  double get sugarConsumed => (sugarsPer100g ?? 0) * quantityGrams / 100;

  double get saturatedFatConsumed =>
      (saturatedFatPer100g ?? 0) * quantityGrams / 100;

  double get energyConsumed => (energyKcalPer100g ?? 0) * quantityGrams / 100;

  double get estimatedCarbonConsumed =>
      estimatedCarbonPerKg * quantityGrams / 1000;

  factory ConsumptionRecord.fromAnalysis({
    required String id,
    required ProductAnalysis analysis,
    required double quantityGrams,
    DateTime? consumedAt,
  }) {
    final nutrition = analysis.product.nutrition;
    return ConsumptionRecord(
      id: id,
      consumedAt: consumedAt ?? DateTime.now(),
      quantityGrams: quantityGrams,
      productName: analysis.product.name,
      brand: analysis.product.brand,
      barcode: analysis.product.barcode,
      halalStatus: analysis.halalStatus,
      halalConfidence: analysis.halalConfidence,
      healthScore: analysis.healthScore,
      ecoScore: analysis.ecoScore,
      estimatedCarbonPerKg: analysis.estimatedCarbon,
      sugarsPer100g: nutrition.sugars,
      saturatedFatPer100g: nutrition.saturatedFat,
      energyKcalPer100g: nutrition.energyKcal,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'consumedAt': Timestamp.fromDate(consumedAt),
      'quantityGrams': quantityGrams,
      'productName': productName,
      'brand': brand,
      'barcode': barcode,
      'halalStatus': halalStatus.name,
      'halalConfidence': halalConfidence,
      'healthScore': healthScore,
      'ecoScore': ecoScore,
      'estimatedCarbonPerKg': estimatedCarbonPerKg,
      'sugarsPer100g': sugarsPer100g,
      'saturatedFatPer100g': saturatedFatPer100g,
      'energyKcalPer100g': energyKcalPer100g,
    };
  }

  factory ConsumptionRecord.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['consumedAt'];
    final consumedAt = rawDate is Timestamp
        ? rawDate.toDate()
        : DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now();

    return ConsumptionRecord(
      id: id,
      consumedAt: consumedAt,
      quantityGrams: _number(map['quantityGrams']) ?? 100,
      productName: map['productName']?.toString() ?? 'Unknown product',
      brand: map['brand']?.toString() ?? 'Unknown',
      barcode: map['barcode']?.toString() ?? '',
      halalStatus: HalalStatus.values.firstWhere(
        (value) => value.name == map['halalStatus'],
        orElse: () => HalalStatus.unknown,
      ),
      halalConfidence: (_number(map['halalConfidence']) ?? 0).round(),
      healthScore: (_number(map['healthScore']) ?? 0).round(),
      ecoScore: (_number(map['ecoScore']) ?? 0).round(),
      estimatedCarbonPerKg: _number(map['estimatedCarbonPerKg']) ?? 0,
      sugarsPer100g: _number(map['sugarsPer100g']),
      saturatedFatPer100g: _number(map['saturatedFatPer100g']),
      energyKcalPer100g: _number(map['energyKcalPer100g']),
    );
  }

  static double? _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
