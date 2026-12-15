import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/production_idea.dart';

class ProductSuggestion {
  const ProductSuggestion({this.name, this.categoryId, this.unit});

  final String? name;
  final String? categoryId;
  final String? unit;
}

class AIService {
  const AIService(this._client);

  final SupabaseClient _client;

  Future<({List<ProductionIdea> ideas, bool truncated})>
  planProduction() async {
    final response = await _client.functions.invoke('plan-production');
    final data = response.data as Map<String, dynamic>;
    return (
      ideas: (data['ideas'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(ProductionIdea.fromJson)
          .toList(),
      truncated: data['truncated'] as bool,
    );
  }

  Future<ProductSuggestion> identifyProduct(Uint8List bytes) async {
    final response = await _client.functions.invoke(
      'identify-product',
      body: {'image': base64Encode(bytes)},
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Respuesta de identificación no válida');
    }
    return ProductSuggestion(
      name: data['name'] as String?,
      categoryId: data['category_id'] as String?,
      unit: data['unit'] as String?,
    );
  }
}
