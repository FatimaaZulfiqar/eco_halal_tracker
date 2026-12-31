import '../models/health_profile.dart';
import '../models/product_analysis.dart';
import '../models/product_recommendation.dart';
import 'analysis_service.dart';
import 'open_food_facts_service.dart';

class RecommendationService {
  RecommendationService({
    OpenFoodFactsService? productService,
    AnalysisService? analysisService,
  })  : _productService = productService ?? OpenFoodFactsService(),
        _analysisService = analysisService ?? AnalysisService();

  final OpenFoodFactsService _productService;
  final AnalysisService _analysisService;

  Future<ProductRecommendation> recommend({
    required ProductAnalysis analysis,
    required UserHealthRequirements requirements,
  }) async {
    final concerns = _concerns(analysis.product.nutrition, requirements);
    if (!requirements.hasAnyPreference) {
      return const ProductRecommendation(
        summary:
            'Add health preferences in Account to receive personalized product advice.',
        guidance:
            'The halal and eco analysis is still available for this product.',
        alternatives: [],
        shouldLimit: false,
      );
    }

    if (concerns.isEmpty) {
      return ProductRecommendation(
        summary: _positiveSummary(requirements),
        guidance:
            'Keep checking serving size and the complete nutrition label before consuming it.',
        alternatives: const [],
        shouldLimit: false,
      );
    }

    final alternatives = await _findAlternatives(analysis, requirements);
    return ProductRecommendation(
      summary: concerns.join(' '),
      guidance: alternatives.isEmpty
          ? _fallbackGuidance(analysis.product.nutrition, requirements)
          : 'These options have a better match based on the available nutrition data. Verify the label and halal certification before choosing one.',
      alternatives: alternatives,
      shouldLimit: true,
    );
  }

  Future<List<RecommendedProduct>> _findAlternatives(
    ProductAnalysis original,
    UserHealthRequirements requirements,
  ) async {
    final categories = _alternativeCategories(original.product);
    if (categories.isEmpty) return const [];

    final candidateByBarcode = <String, ProductInfo>{};
    for (final category in categories) {
      try {
        final matches = await _productService.fetchProductsInCategory(category);
        for (final product in matches) {
          candidateByBarcode[product.barcode] = product;
        }
        if (candidateByBarcode.length >= 15) break;
      } catch (_) {
        continue;
      }
    }

    final ranked = <_RankedProduct>[];
    final seenNames = <String>{};
    for (final product in candidateByBarcode.values) {
      if (product.barcode == original.product.barcode) continue;
      final normalizedName = product.name.toLowerCase().replaceAll(
            RegExp(r'[^a-z0-9]+'),
            '',
          );
      if (normalizedName.isEmpty || !seenNames.add(normalizedName)) continue;

      final candidate = _analysisService.analyze(
        product: product,
        requirements: requirements,
      );
      if (candidate.halalStatus == HalalStatus.haram) continue;

      final improvement = _improvementScore(
        original.product.nutrition,
        product.nutrition,
        requirements,
      );
      if (improvement <= 0 || candidate.healthScore <= original.healthScore) {
        continue;
      }

      ranked.add(
        _RankedProduct(
          score: improvement,
          value: RecommendedProduct(
            product: product,
            healthScore: candidate.healthScore,
            reason: _alternativeReason(
              original.product.nutrition,
              product.nutrition,
              requirements,
            ),
          ),
        ),
      );
    }

    ranked.sort((a, b) => b.score.compareTo(a.score));
    return ranked.take(3).map((item) => item.value).toList();
  }

  List<String> _alternativeCategories(ProductInfo product) {
    final categories = product.categoryTags.reversed.toList();
    final english = categories.where((tag) => tag.startsWith('en:'));
    final fallback = categories.where((tag) => !tag.startsWith('en:'));
    return {...english, ...fallback}.take(3).toList();
  }

  List<String> _concerns(
    NutritionInfo nutrition,
    UserHealthRequirements requirements,
  ) {
    final messages = <String>[];
    if (requirements.hasDiabetes) {
      final sugar = nutrition.sugars;
      if (sugar == null) {
        messages
            .add('Sugar data is missing, so diabetes suitability is unclear.');
      } else if (sugar > 22.5) {
        messages.add(
          'This product is high in sugar (${_value(sugar)} g per 100 g), so a lower-sugar product would better match your diabetes preference.',
        );
      } else if (sugar > 5) {
        messages.add(
          'This product has moderate sugar (${_value(sugar)} g per 100 g). Compare it with a lower-sugar option.',
        );
      }
    }

    if (requirements.hasHighCholesterol) {
      final saturatedFat = nutrition.saturatedFat;
      if (saturatedFat == null) {
        messages.add(
          'Saturated-fat data is missing, so the cholesterol preference cannot be checked.',
        );
      } else if (saturatedFat > 5) {
        messages.add(
          'This product is high in saturated fat (${_value(saturatedFat)} g per 100 g), so try an option with less saturated fat.',
        );
      } else if (saturatedFat > 1.5) {
        messages.add(
          'This product has moderate saturated fat (${_value(saturatedFat)} g per 100 g). A lower-saturated-fat option may fit better.',
        );
      }
    }

    if (requirements.managingWeight && (nutrition.energyKcal ?? 0) > 400) {
      messages.add(
        'This product is energy dense (${_value(nutrition.energyKcal!)} kcal per 100 g). Consider a less energy-dense option.',
      );
    }
    return messages;
  }

  double _improvementScore(
    NutritionInfo original,
    NutritionInfo candidate,
    UserHealthRequirements requirements,
  ) {
    var score = 0.0;
    if (requirements.hasDiabetes &&
        original.sugars != null &&
        candidate.sugars != null) {
      score += original.sugars! - candidate.sugars!;
    }
    if (requirements.hasHighCholesterol &&
        original.saturatedFat != null &&
        candidate.saturatedFat != null) {
      score += (original.saturatedFat! - candidate.saturatedFat!) * 3;
    }
    if (requirements.managingWeight &&
        original.energyKcal != null &&
        candidate.energyKcal != null) {
      score += (original.energyKcal! - candidate.energyKcal!) / 25;
    }
    return score;
  }

  String _alternativeReason(
    NutritionInfo original,
    NutritionInfo candidate,
    UserHealthRequirements requirements,
  ) {
    final reasons = <String>[];
    if (requirements.hasDiabetes &&
        original.sugars != null &&
        candidate.sugars != null &&
        candidate.sugars! < original.sugars!) {
      reasons
          .add('${_value(original.sugars! - candidate.sugars!)} g less sugar');
    }
    if (requirements.hasHighCholesterol &&
        original.saturatedFat != null &&
        candidate.saturatedFat != null &&
        candidate.saturatedFat! < original.saturatedFat!) {
      reasons.add(
        '${_value(original.saturatedFat! - candidate.saturatedFat!)} g less saturated fat',
      );
    }
    if (requirements.managingWeight &&
        original.energyKcal != null &&
        candidate.energyKcal != null &&
        candidate.energyKcal! < original.energyKcal!) {
      reasons.add(
        '${_value(original.energyKcal! - candidate.energyKcal!)} fewer kcal',
      );
    }
    return '${reasons.join(' and ')} per 100 g.';
  }

  String _fallbackGuidance(
    NutritionInfo nutrition,
    UserHealthRequirements requirements,
  ) {
    final checks = <String>[];
    if (requirements.hasDiabetes) {
      final target = nutrition.sugars;
      checks.add(
        target == null
            ? 'clear sugar information'
            : 'less than ${_value(target)} g sugar per 100 g',
      );
    }
    if (requirements.hasHighCholesterol) {
      final target = nutrition.saturatedFat;
      checks.add(
        target == null
            ? 'clear saturated-fat information'
            : 'less than ${_value(target)} g saturated fat per 100 g',
      );
    }
    if (requirements.managingWeight) {
      checks.add('lower energy per 100 g');
    }
    return 'No suitable alternative was found in the product database. Try another product in the same category with ${checks.join(', ')}.';
  }

  String _positiveSummary(UserHealthRequirements requirements) {
    final checked = <String>[];
    if (requirements.hasDiabetes) checked.add('sugar');
    if (requirements.hasHighCholesterol) checked.add('saturated fat');
    if (requirements.managingWeight) checked.add('energy and fat');
    return 'No major concern was found for your selected preferences using the available ${checked.join(', ')} data.';
  }

  String _value(double value) => value.toStringAsFixed(value >= 10 ? 0 : 1);
}

class _RankedProduct {
  const _RankedProduct({required this.score, required this.value});

  final double score;
  final RecommendedProduct value;
}
