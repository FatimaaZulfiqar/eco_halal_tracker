import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product_analysis.dart';

class OpenFoodFactsService {
  static const _userAgent =
      'EcoHalalTracker/1.0 (eco-halal-tracker.firebaseapp.com)';

  Future<ProductInfo> fetchProduct(String barcode) async {
    final cleanBarcode = barcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanBarcode.isEmpty) {
      throw const ProductLookupException('Please enter a valid barcode.');
    }

    final sample = _sampleProduct(cleanBarcode);
    if (sample != null) return sample;

    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v2/product/$cleanBarcode.json',
    );
    final response = await http.get(uri, headers: const {
      'User-Agent': _userAgent,
    });

    if (response.statusCode != 200) {
      throw const ProductLookupException('Product API request failed.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['status'] == 0 || data['product'] == null) {
      throw const ProductLookupException(
        'Product not found in Open Food Facts.',
      );
    }

    final product = (data['product'] as Map).cast<String, dynamic>();
    return _productFromMap(product, fallbackBarcode: cleanBarcode);
  }

  Future<List<ProductInfo>> fetchProductsInCategory(
    String categoryTag, {
    int limit = 30,
  }) async {
    final cleanCategory = categoryTag.trim();
    if (cleanCategory.isEmpty) return const [];

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/search',
      {
        'categories_tags': cleanCategory,
        'page_size': '$limit',
        'sort_by': 'popularity_key',
        'fields': [
          'code',
          'product_name',
          'product_name_en',
          'brands',
          'ingredients_text',
          'ingredients_text_en',
          'image_front_url',
          'image_url',
          'nutriments',
          'categories_tags',
          'labels_tags',
        ].join(','),
      },
    );
    final response = await http.get(uri, headers: const {
      'User-Agent': _userAgent,
    });
    if (response.statusCode != 200) return const [];

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final products = data['products'];
    if (products is! List) return const [];

    return products
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .map(
          (item) => _productFromMap(
            item,
            fallbackBarcode: item['code']?.toString() ?? '',
          ),
        )
        .where((product) => product.name != 'Unknown')
        .toList();
  }

  ProductInfo? _sampleProduct(String barcode) {
    if (barcode != '3017620422003') return null;

    return const ProductInfo(
      barcode: '3017620422003',
      name: 'Nutella',
      brand: 'Ferrero',
      imageUrl: '',
      ingredientsText:
          'Sugar, palm oil, hazelnuts, skimmed milk powder, cocoa, lecithins, vanillin',
      nutrition: NutritionInfo(
        energyKcal: 539,
        sugars: 56.3,
        carbohydrates: 57.5,
        fat: 30.9,
        saturatedFat: 10.6,
        salt: 0.107,
      ),
      categoryTags: ['en:chocolate-spreads'],
    );
  }

  ProductInfo _productFromMap(
    Map<String, dynamic> product, {
    required String fallbackBarcode,
  }) {
    final nutriments =
        (product['nutriments'] as Map?)?.cast<String, dynamic>() ?? {};
    final categories = product['categories_tags'];
    final labels = product['labels_tags'];

    return ProductInfo(
      barcode: product['code']?.toString() ?? fallbackBarcode,
      name: _readText(product, ['product_name_en', 'product_name']),
      brand: _readText(product, ['brands']),
      ingredientsText: _readText(
        product,
        ['ingredients_text_en', 'ingredients_text'],
      ),
      imageUrl: _readText(product, ['image_front_url', 'image_url']),
      nutrition: NutritionInfo(
        energyKcal: _readNumber(nutriments, ['energy-kcal_100g']),
        sugars: _readNumber(nutriments, ['sugars_100g']),
        carbohydrates: _readNumber(nutriments, ['carbohydrates_100g']),
        fat: _readNumber(nutriments, ['fat_100g']),
        saturatedFat: _readNumber(nutriments, ['saturated-fat_100g']),
        salt: _readNumber(nutriments, ['salt_100g']),
      ),
      categoryTags: categories is List
          ? categories.map((item) => item.toString()).toList()
          : const [],
      labelTags: labels is List
          ? labels.map((item) => item.toString()).toList()
          : const [],
    );
  }

  String _readText(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return 'Unknown';
  }

  double? _readNumber(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
    }
    return null;
  }
}

class ProductLookupException implements Exception {
  const ProductLookupException(this.message);

  final String message;

  @override
  String toString() => message;
}
