import 'package:eco_halal_tracker_app/models/health_profile.dart';
import 'package:eco_halal_tracker_app/models/product_analysis.dart';
import 'package:eco_halal_tracker_app/services/analysis_service.dart';
import 'package:eco_halal_tracker_app/services/open_food_facts_service.dart';
import 'package:eco_halal_tracker_app/services/recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recommends a lower-sugar and lower-saturated-fat alternative',
      () async {
    const requirements = UserHealthRequirements(
      hasDiabetes: true,
      hasHighCholesterol: true,
    );
    const original = ProductInfo(
      barcode: '1',
      name: 'Original spread',
      brand: 'Example',
      ingredientsText: 'Sugar, cocoa, milk',
      imageUrl: '',
      categoryTags: [
        'en:beverages',
        'en:colas',
        'pt:bebidas-cafeina',
      ],
      nutrition: NutritionInfo(
        energyKcal: 500,
        sugars: 50,
        saturatedFat: 10,
      ),
    );
    final analysis = AnalysisService().analyze(
      product: original,
      requirements: requirements,
    );
    final service = RecommendationService(
      productService: _FakeProductService(),
    );

    final result = await service.recommend(
      analysis: analysis,
      requirements: requirements,
    );

    expect(result.shouldLimit, isTrue);
    expect(result.alternatives, hasLength(1));
    expect(result.alternatives.single.product.name, 'Better spread');
    expect(result.alternatives.single.reason, contains('less sugar'));
  });
}

class _FakeProductService extends OpenFoodFactsService {
  @override
  Future<List<ProductInfo>> fetchProductsInCategory(
    String categoryTag, {
    int limit = 30,
  }) async {
    if (categoryTag != 'en:colas') return const [];
    return const [
      ProductInfo(
        barcode: '2',
        name: 'Better spread',
        brand: 'Example',
        ingredientsText: 'Cocoa, milk, sugar',
        imageUrl: '',
        categoryTags: ['en:spreads'],
        nutrition: NutritionInfo(
          energyKcal: 300,
          sugars: 12,
          saturatedFat: 2,
        ),
      ),
    ];
  }
}
