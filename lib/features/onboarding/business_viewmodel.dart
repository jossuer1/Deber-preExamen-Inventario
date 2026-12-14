import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/business.dart';
import '../../models/business_type.dart';
import '../../services/business_service.dart';

class BusinessViewModel extends ChangeNotifier {
  BusinessViewModel(this._service, this._ownerId);

  final BusinessService _service;
  final String _ownerId;

  Business? business;
  List<BusinessType> types = const [];
  String? loadError;
  String? saveError;
  bool loading = true;
  bool saving = false;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    loadError = null;
    _notify();
    try {
      business = await _service.getBusiness(_ownerId);
      if (business == null && !_disposed) {
        types = await _service.getBusinessTypes();
      }
    } on Exception {
      loadError = 'No se pudo cargar tu negocio. Inténtalo de nuevo.';
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> create({
    required String businessTypeId,
    required String name,
    required String city,
  }) async {
    if (loading || saving || business != null) return;
    saving = true;
    saveError = null;
    _notify();

    try {
      await _service.createBusiness(
        businessTypeId: businessTypeId,
        name: name.trim(),
        city: city.trim().isEmpty ? null : city.trim(),
      );
      if (!_disposed) await load();
    } on PostgrestException catch (error) {
      if (error.code == '23505' && !_disposed) {
        await load();
        if (business == null && loadError == null) {
          saveError = 'No se pudo guardar el negocio. Inténtalo de nuevo.';
        }
      } else {
        saveError = 'No se pudo guardar el negocio. Inténtalo de nuevo.';
      }
    } on Exception {
      saveError = 'No se pudo guardar el negocio. Inténtalo de nuevo.';
    } finally {
      saving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
