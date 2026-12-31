import 'product_analysis.dart';

class RecommendedProduct {
  const RecommendedProduct({
    required this.product,
    required this.reason,
    required this.healthScore,
  });

  final ProductInfo product;
  final String reason;
  final int healthScore;
}

class ProductRecommendation {
  const ProductRecommendation({
    required this.summary,
    required this.guidance,
    required this.alternatives,
    required this.shouldLimit,
  });

  final String summary;
  final String guidance;
  final List<RecommendedProduct> alternatives;
  final bool shouldLimit;
}
