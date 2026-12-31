import '../models/product_analysis.dart';
import '../models/health_profile.dart';

class AnalysisService {
  ProductAnalysis analyze({
    required ProductInfo product,
    required UserHealthRequirements requirements,
  }) {
    final ingredientNames = _splitIngredients(product.ingredientsText);
    final ingredients = ingredientNames.map(_classifyIngredient).toList();
    final halalStatus = _overallHalalStatus(ingredients);
    final confidence = _confidence(
      ingredients,
      hasHalalLabel: product.labelTags.any(
        (tag) => tag == 'en:halal' || tag.endsWith(':halal'),
      ),
    );
    final carbon = _estimateCarbon(ingredientNames);
    final ecoScore = _ecoScore(carbon);
    final healthResult = _healthMessages(product.nutrition, requirements);

    return ProductAnalysis(
      product: product,
      halalStatus: halalStatus,
      halalConfidence: confidence,
      ingredients: ingredients,
      healthScore: healthResult.score,
      ecoScore: ecoScore,
      estimatedCarbon: carbon,
      messages: [
        ..._halalMessages(halalStatus),
        ..._ecoMessages(carbon),
        ...healthResult.messages,
      ],
    );
  }

  List<String> _splitIngredients(String text) {
    if (text.trim().isEmpty || text == 'Unknown') return [];

    return text
        .replaceAll(RegExp(r'[()]'), ',')
        .split(RegExp(r'[,;.\n]'))
        .map((item) => item.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((item) => item.isNotEmpty)
        .take(40)
        .toList();
  }

  IngredientResult _classifyIngredient(String ingredient) {
    final value = ingredient.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    if (_containsAny(value, _nonIntoxicatingAlcoholTerms)) {
      return IngredientResult(
        name: ingredient,
        status: HalalStatus.halal,
        reason: 'Matches a non-intoxicating or alcohol-free term.',
      );
    }

    final haramTerm = _firstMatch(value, _haramTerms);
    if (haramTerm != null) {
      return IngredientResult(
        name: ingredient,
        status: HalalStatus.haram,
        reason: 'Contains or may refer to $haramTerm.',
      );
    }

    final mushboohTerm = _firstMatch(value, _mushboohTerms);
    if (mushboohTerm != null) {
      return IngredientResult(
        name: ingredient,
        status: HalalStatus.mushbooh,
        reason: '$mushboohTerm needs source verification.',
      );
    }

    final halalTerm = _firstMatch(value, _halalTerms);
    if (halalTerm != null) {
      return IngredientResult(
        name: ingredient,
        status: HalalStatus.halal,
        reason: 'Matches generally halal ingredient data.',
      );
    }

    return IngredientResult(
      name: ingredient,
      status: HalalStatus.unknown,
      reason: 'Not found in the local halal knowledge base.',
    );
  }

  HalalStatus _overallHalalStatus(List<IngredientResult> ingredients) {
    if (ingredients.isEmpty) return HalalStatus.unknown;
    if (ingredients.any((item) => item.status == HalalStatus.haram)) {
      return HalalStatus.haram;
    }
    if (ingredients.any((item) => item.status == HalalStatus.mushbooh)) {
      return HalalStatus.mushbooh;
    }

    // Unknown terms lower confidence but do not automatically make a product
    // doubtful. Mushbooh is reserved for ingredients with a known source risk.
    return HalalStatus.halal;
  }

  int _confidence(
    List<IngredientResult> ingredients, {
    required bool hasHalalLabel,
  }) {
    if (ingredients.isEmpty) return 35;

    var score = 96;
    for (final item in ingredients) {
      switch (item.status) {
        case HalalStatus.haram:
          score -= 22;
          break;
        case HalalStatus.mushbooh:
          score -= 12;
          break;
        case HalalStatus.unknown:
          score -= 5;
          break;
        case HalalStatus.halal:
          break;
      }
    }

    if (hasHalalLabel &&
        !ingredients.any((item) => item.status == HalalStatus.haram)) {
      score += 8;
    }

    return score.clamp(35, 98).toInt();
  }

  double _estimateCarbon(List<String> ingredients) {
    if (ingredients.isEmpty) return 0;

    final total = ingredients.fold<double>(0, (sum, ingredient) {
      final lower = ingredient.toLowerCase();
      for (final factor in _carbonFactors) {
        if (factor.terms.any((term) => lower.contains(term))) {
          return sum + factor.value;
        }
      }
      return sum + 1.2;
    });

    return double.parse((total / ingredients.length).toStringAsFixed(1));
  }

  int _ecoScore(double carbon) {
    if (carbon == 0) return 50;
    if (carbon > 8) return 42;
    if (carbon > 3) return 66;
    return 88;
  }

  _HealthResult _healthMessages(
    NutritionInfo nutrition,
    UserHealthRequirements requirements,
  ) {
    final messages = <HealthMessage>[];
    var score = 100;

    if (requirements.hasDiabetes) {
      if (nutrition.sugars == null) {
        messages.add(
          const HealthMessage(
            title: 'Sugar data unavailable',
            message:
                'The product record does not contain enough sugar data for the diabetes preference.',
            risk: HealthRisk.caution,
          ),
        );
        score -= 5;
      } else if (nutrition.sugars! > 22.5) {
        messages.add(
          HealthMessage(
            title: 'Diabetic warning',
            message: 'High sugar: ${nutrition.sugars}g per 100g.',
            risk: HealthRisk.warning,
          ),
        );
        score -= 22;
      } else if (nutrition.sugars! > 5) {
        messages.add(
          HealthMessage(
            title: 'Diabetic caution',
            message: 'Moderate sugar: ${nutrition.sugars}g per 100g.',
            risk: HealthRisk.caution,
          ),
        );
        score -= 10;
      }

      if ((nutrition.carbohydrates ?? 0) > 40) {
        messages.add(
          HealthMessage(
            title: 'Carbohydrate caution',
            message:
                'High carbohydrate level: ${nutrition.carbohydrates}g per 100g.',
            risk: HealthRisk.caution,
          ),
        );
        score -= 8;
      }
    }

    if (requirements.managingWeight) {
      if ((nutrition.energyKcal ?? 0) > 400) {
        messages.add(
          HealthMessage(
            title: 'Obesity warning',
            message: 'Energy dense product: ${nutrition.energyKcal} kcal.',
            risk: HealthRisk.warning,
          ),
        );
        score -= 18;
      }

      if ((nutrition.fat ?? 0) > 17.5) {
        messages.add(
          HealthMessage(
            title: 'Fat caution',
            message: 'High fat: ${nutrition.fat}g per 100g.',
            risk: HealthRisk.caution,
          ),
        );
        score -= 8;
      }
    }

    if (requirements.hasHighCholesterol) {
      if (nutrition.saturatedFat == null) {
        messages.add(
          const HealthMessage(
            title: 'Saturated-fat data unavailable',
            message:
                'The product record cannot be checked against the high-cholesterol preference.',
            risk: HealthRisk.caution,
          ),
        );
        score -= 5;
      } else if (nutrition.saturatedFat! > 5) {
        messages.add(
          HealthMessage(
            title: 'High saturated fat',
            message:
                'Contains ${nutrition.saturatedFat}g saturated fat per 100g.',
            risk: HealthRisk.warning,
          ),
        );
        score -= 18;
      } else if (nutrition.saturatedFat! > 1.5) {
        messages.add(
          HealthMessage(
            title: 'Saturated-fat caution',
            message:
                'Contains ${nutrition.saturatedFat}g saturated fat per 100g.',
            risk: HealthRisk.caution,
          ),
        );
        score -= 8;
      }
    }

    if (messages.isEmpty) {
      messages.add(
        HealthMessage(
          title: 'Health fit',
          message: requirements.hasAnyPreference
              ? 'No major warning was found for the selected health preferences using the available nutrition data.'
              : 'Select health preferences in Account for personalized nutrition checks.',
          risk: HealthRisk.safe,
        ),
      );
    }

    return _HealthResult(
        score: score.clamp(0, 100).toInt(), messages: messages);
  }

  List<HealthMessage> _halalMessages(HalalStatus status) {
    switch (status) {
      case HalalStatus.haram:
        return const [
          HealthMessage(
            title: 'Avoid product',
            message:
                'A haram ingredient was detected. Choose a halal-certified alternative.',
            risk: HealthRisk.warning,
          ),
        ];
      case HalalStatus.mushbooh:
        return const [
          HealthMessage(
            title: 'Verify before use',
            message:
                'Some ingredients are doubtful or unknown. Check certification or manufacturer source.',
            risk: HealthRisk.caution,
          ),
        ];
      case HalalStatus.halal:
        return const [
          HealthMessage(
            title: 'Halal result',
            message:
                'No haram or doubtful ingredient was detected in the available data.',
            risk: HealthRisk.safe,
          ),
        ];
      case HalalStatus.unknown:
        return const [
          HealthMessage(
            title: 'Ingredient data missing',
            message: 'The API did not provide enough ingredient data.',
            risk: HealthRisk.caution,
          ),
        ];
    }
  }

  List<HealthMessage> _ecoMessages(double carbon) {
    if (carbon > 8) {
      return const [
        HealthMessage(
          title: 'Eco suggestion',
          message:
              'This product may have a higher ingredient footprint. Prefer plant-based or less processed alternatives.',
          risk: HealthRisk.caution,
        ),
      ];
    }

    return const [
      HealthMessage(
        title: 'Eco suggestion',
        message:
            'The estimated ingredient footprint is within the lower range.',
        risk: HealthRisk.safe,
      ),
    ];
  }

  String? _firstMatch(String value, List<String> terms) {
    for (final term in terms) {
      final escaped = RegExp.escape(term);
      final pattern = RegExp('(^|[^a-z0-9])$escaped([^a-z0-9]|\$)');
      if (pattern.hasMatch(value)) return term;
    }
    return null;
  }

  bool _containsAny(String value, List<String> terms) {
    return terms.any(value.contains);
  }
}

class _HealthResult {
  const _HealthResult({
    required this.score,
    required this.messages,
  });

  final int score;
  final List<HealthMessage> messages;
}

class _CarbonFactor {
  const _CarbonFactor(this.terms, this.value);

  final List<String> terms;
  final double value;
}

const _haramTerms = [
  'pork',
  'bacon',
  'ham',
  'lard',
  'pork gelatin',
  'gelatine pork',
  'wine',
  'beer',
  'rum',
  'ethanol',
  'alcohol',
];

const _mushboohTerms = [
  'gelatin',
  'gelatine',
  'e471',
  'e472',
  'mono- and diglycerides',
  'diglycerides',
  'enzymes',
  'rennet',
  'glycerol',
  'emulsifier',
  'vanilla extract',
];

const _halalTerms = [
  'water',
  'wheat',
  'rice',
  'corn',
  'sugar',
  'salt',
  'milk',
  'cocoa',
  'oat',
  'soy',
  'sunflower',
  'olive',
  'vegetable oil',
  'chickpea',
  'lentil',
  'pea protein',
  'fruit',
  'date',
  'almond',
  'carbonated water',
  'carbon dioxide',
  'carbonic acid',
  'caramel',
  'e150',
  'e150d',
  'phosphoric acid',
  'e338',
  'caffeine',
  'citric acid',
  'sodium citrate',
  'aspartame',
  'acesulfame',
  'steviol glycosides',
  'cyclamate',
  'phenylalanine',
  'natural flavour',
  'natural flavouring',
  'natural flavours',
  'natural flavourings',
  'natural flavor',
  'natural flavoring',
  'natural flavors',
  'natural flavorings',
  'acidifier',
  'acidity regulator',
  'acid',
  'colour',
  'colouring',
  'color',
  'coloring',
  'sweetener',
  'sweeteners',
  'sodium citrates',
  'plant extract',
  'plant extracts',
];

const _nonIntoxicatingAlcoholTerms = [
  'sugar alcohol',
  'sugar-alcohol',
  'alcohol-free',
  'alcohol free',
];

const _carbonFactors = [
  _CarbonFactor(['beef'], 27),
  _CarbonFactor(['lamb', 'mutton'], 24),
  _CarbonFactor(['cheese'], 13.5),
  _CarbonFactor(['chocolate', 'cocoa'], 5),
  _CarbonFactor(['chicken'], 6.9),
  _CarbonFactor(['milk', 'cream', 'butter'], 3.2),
  _CarbonFactor(['rice'], 2.7),
  _CarbonFactor(['wheat', 'flour', 'bread'], 1.4),
  _CarbonFactor(['corn', 'maize'], 1.1),
  _CarbonFactor(['lentil', 'beans', 'chickpea', 'pea'], 0.9),
  _CarbonFactor(['vegetable', 'fruit', 'date'], 0.5),
];
