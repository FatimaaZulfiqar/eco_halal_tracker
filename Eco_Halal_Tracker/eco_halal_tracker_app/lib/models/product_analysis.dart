enum HalalStatus { halal, haram, mushbooh, unknown }

enum HealthRisk { safe, caution, warning }

class ProductInfo {
  const ProductInfo({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.ingredientsText,
    required this.imageUrl,
    required this.nutrition,
    this.categoryTags = const [],
    this.labelTags = const [],
  });

  final String barcode;
  final String name;
  final String brand;
  final String ingredientsText;
  final String imageUrl;
  final NutritionInfo nutrition;
  final List<String> categoryTags;
  final List<String> labelTags;
}

class NutritionInfo {
  const NutritionInfo({
    this.energyKcal,
    this.sugars,
    this.carbohydrates,
    this.fat,
    this.saturatedFat,
    this.salt,
  });

  final double? energyKcal;
  final double? sugars;
  final double? carbohydrates;
  final double? fat;
  final double? saturatedFat;
  final double? salt;
}

class IngredientResult {
  const IngredientResult({
    required this.name,
    required this.status,
    required this.reason,
  });

  final String name;
  final HalalStatus status;
  final String reason;
}

class HealthMessage {
  const HealthMessage({
    required this.title,
    required this.message,
    required this.risk,
  });

  final String title;
  final String message;
  final HealthRisk risk;
}

class ProductAnalysis {
  const ProductAnalysis({
    required this.product,
    required this.halalStatus,
    required this.halalConfidence,
    required this.ingredients,
    required this.healthScore,
    required this.ecoScore,
    required this.estimatedCarbon,
    required this.messages,
  });

  final ProductInfo product;
  final HalalStatus halalStatus;
  final int halalConfidence;
  final List<IngredientResult> ingredients;
  final int healthScore;
  final int ecoScore;
  final double estimatedCarbon;
  final List<HealthMessage> messages;

  int get overallScore {
    return ((halalConfidence + healthScore + ecoScore) / 3).round();
  }
}

String halalStatusLabel(HalalStatus status) {
  switch (status) {
    case HalalStatus.halal:
      return 'Halal';
    case HalalStatus.haram:
      return 'Haram';
    case HalalStatus.mushbooh:
      return 'Mushbooh';
    case HalalStatus.unknown:
      return 'Unknown';
  }
}
