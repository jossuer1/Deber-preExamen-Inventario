import 'package:supabase_flutter/supabase_flutter.dart';

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.address,
    this.city,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String? address;
  final String? city;
  final double? latitude;
  final double? longitude;

  factory Supplier.fromJson(Map<String, dynamic> row) => Supplier(
    id: row['id'] as String,
    name: row['name'] as String,
    address: row['address'] as String?,
    city: row['city'] as String?,
    latitude: (row['latitude'] as num?)?.toDouble(),
    longitude: (row['longitude'] as num?)?.toDouble(),
  );
}

class SupplierService {
  const SupplierService(this._client);

  final SupabaseClient _client;

  Future<List<Supplier>> list(String businessId) async {
    final suppliers = <Supplier>[];
    const pageSize = 100;
    for (var start = 0; ; start += pageSize) {
      final rows = await _client
          .from('suppliers')
          .select('id,name,address,city,latitude,longitude')
          .eq('business_id', businessId)
          .order('name')
          .order('id')
          .range(start, start + pageSize - 1);
      suppliers.addAll(rows.map(Supplier.fromJson));
      if (rows.length < pageSize) return suppliers;
    }
  }

  Future<void> save({
    required String businessId,
    String? supplierId,
    required String name,
    String? address,
    String? city,
    double? latitude,
    double? longitude,
  }) async {
    final values = {
      'name': name,
      'address': address,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
    };
    if (supplierId == null) {
      await _client.from('suppliers').insert({
        ...values,
        'business_id': businessId,
      });
    } else {
      await _client
          .from('suppliers')
          .update(values)
          .eq('business_id', businessId)
          .eq('id', supplierId)
          .select('id')
          .single();
    }
  }
}
