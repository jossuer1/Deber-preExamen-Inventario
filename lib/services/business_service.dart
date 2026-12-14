import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/business.dart';
import '../models/business_type.dart';

abstract interface class BusinessService {
  Future<Business?> getBusiness(String ownerId);
  Future<List<BusinessType>> getBusinessTypes();
  Future<void> createBusiness({
    required String businessTypeId,
    required String name,
    String? city,
  });
}

class SupabaseBusinessService implements BusinessService {
  const SupabaseBusinessService(this._client);

  final SupabaseClient _client;

  @override
  Future<Business?> getBusiness(String ownerId) async {
    final row = await _client
        .from('businesses')
        .select()
        .eq('owner_id', ownerId)
        .maybeSingle();
    return row == null ? null : Business.fromJson(row);
  }

  @override
  Future<List<BusinessType>> getBusinessTypes() async {
    final rows = await _client.from('business_types').select().order('name');
    return rows.map(BusinessType.fromJson).toList(growable: false);
  }

  @override
  Future<void> createBusiness({
    required String businessTypeId,
    required String name,
    String? city,
  }) async {
    await _client.rpc<String>(
      'create_business',
      params: {
        'p_business_type_id': businessTypeId,
        'p_name': name,
        'p_city': city,
      },
    );
  }
}
