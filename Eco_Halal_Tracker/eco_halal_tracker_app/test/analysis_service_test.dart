import 'package:eco_halal_tracker_app/models/health_profile.dart';
import 'package:eco_halal_tracker_app/models/product_analysis.dart';
import 'package:eco_halal_tracker_app/services/analysis_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AnalysisService', () {
    const product = ProductInfo(
      barcode: '1',
      name: 'Sweet spread',
      brand: 'Example',
      ingredientsText: 'Sugar, cocoa, milk',
      imageUrl: '',
      nutrition: NutritionInfo(
        energyKcal: 520,
        sugars: 45,
        carbohydrates: 58,
        fat: 28,
        saturatedFat: 9,
      ),
    );

    test('applies diabetes and cholesterol preferences', () {
      final result = AnalysisService().analyze(
        product: product,
        requirements: const UserHealthRequirements(
          hasDiabetes: true,
          hasHighCholesterol: true,
        ),
      );

      expect(result.healthScore, lessThan(70));
      expect(
        result.messages.any((message) => message.title == 'Diabetic warning'),
        isTrue,
      );
      expect(
        result.messages.any((message) => message.title == 'High saturated fat'),
        isTrue,
      );
    });

    test('does not apply unselected health checks', () {
      final result = AnalysisService().analyze(
        product: product,
        requirements: const UserHealthRequirements(),
      );

      expect(result.healthScore, 100);
      expect(
        result.messages.any((message) => message.title == 'Diabetic warning'),
        isFalse,
      );
    });

    test('classifies common cola ingredients without a false Mushbooh result',
        () {
      const cola = ProductInfo(
        barcode: '5449000000996',
        name: 'Coca-Cola Original',
        brand: 'Coca-Cola',
        ingredientsText:
            'carbonated water, sugar, colour (caramel e150d), acid (phosphoric acid), natural flavourings, caffeine flavouring',
        imageUrl: '',
        nutrition: NutritionInfo(
          energyKcal: 42,
          sugars: 10.6,
          saturatedFat: 0,
        ),
      );

      final result = AnalysisService().analyze(
        product: cola,
        requirements: const UserHealthRequirements(hasDiabetes: true),
      );

      expect(result.halalStatus, HalalStatus.halal);
      expect(result.halalConfidence, greaterThanOrEqualTo(80));
    });

    test('uses whole ingredient terms instead of unsafe substring matches', () {
      const product = ProductInfo(
        barcode: '3',
        name: 'Sparkling drink',
        brand: 'Example',
        ingredientsText: 'Water, champagne flavour, sugar alcohol',
        imageUrl: '',
        nutrition: NutritionInfo(sugars: 1),
      );

      final result = AnalysisService().analyze(
        product: product,
        requirements: const UserHealthRequirements(),
      );

      expect(result.halalStatus, HalalStatus.halal);
      expect(
        result.ingredients.any((item) => item.status == HalalStatus.haram),
        isFalse,
      );
    });

    test('keeps genuinely source-sensitive additives as Mushbooh', () {
      const product = ProductInfo(
        barcode: '4',
        name: 'Snack',
        brand: 'Example',
        ingredientsText: 'Wheat flour, vegetable oil, emulsifier E471',
        imageUrl: '',
        nutrition: NutritionInfo(),
      );

      final result = AnalysisService().analyze(
        product: product,
        requirements: const UserHealthRequirements(),
      );

      expect(result.halalStatus, HalalStatus.mushbooh);
    });
  });
}
