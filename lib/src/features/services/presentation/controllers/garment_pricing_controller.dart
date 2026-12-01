import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/garment_pricing_repository.dart';
import 'package:greenwashco_vendor/src/features/services/data/repositories/garment_pricing_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/services/data/datasources/garment_pricing_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class GarmentPricingState {
  final bool isLoading;
  final List<dynamic> prices;
  final List<dynamic> filteredPrices;
  final String? error;

  GarmentPricingState({
    this.isLoading = false,
    this.prices = const [],
    this.filteredPrices = const [],
    this.error,
  });

  static const _sentinel = Object();

  GarmentPricingState copyWith({
    bool? isLoading,
    List<dynamic>? prices,
    List<dynamic>? filteredPrices,
    Object? error = _sentinel,
  }) {
    return GarmentPricingState(
      isLoading: isLoading ?? this.isLoading,
      prices: prices ?? this.prices,
      filteredPrices: filteredPrices ?? this.filteredPrices,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class GarmentPricingController extends Notifier<GarmentPricingState> {
  late GarmentPricingRepository _repository;

  @override
  GarmentPricingState build() {
    _repository = ref.watch(garmentPricingRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return GarmentPricingState();
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final prices = await _repository.getPriceList();
      state = state.copyWith(isLoading: false, prices: prices, filteredPrices: prices);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String query) {
    if (query.isEmpty) {
      state = state.copyWith(filteredPrices: state.prices);
      return;
    }
    final filtered = state.prices.where((p) {
      final garment = (p['garmentType'] ?? '').toString().toLowerCase();
      final type = (p['serviceType'] ?? '').toString().toLowerCase();
      return garment.contains(query.toLowerCase()) || type.contains(query.toLowerCase());
    }).toList();
    state = state.copyWith(filteredPrices: filtered);
  }

  Future<bool> addPrice(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.createPrice(data);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to add price');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> editPrice(String id, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.updatePrice(id, data);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to update price');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deletePrice(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.deletePrice(id);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to delete price');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deletePrices(List<String> ids) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final results = await Future.wait(ids.map((id) => _repository.deletePrice(id)));
      final success = results.every((r) => r);
      await refresh(force: true);
      if (!success) state = state.copyWith(error: 'Some prices failed to delete');
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Saves one price per service type for a single garment in one round trip —
  // creates entries that don't exist yet and updates ones that do, then
  // refreshes state once instead of once per service type.
  Future<bool> saveGarmentPrices(String garmentType, List<Map<String, dynamic>> changes) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      bool allOk = true;
      for (final change in changes) {
        final existingId = change['existingId'] as String?;
        final bool ok;
        if (existingId != null) {
          ok = await _repository.updatePrice(existingId, {'pricePerPiece': change['pricePerPiece']});
        } else {
          ok = await _repository.createPrice({
            'garmentType': garmentType,
            'serviceType': change['serviceType'],
            'pricePerPiece': change['pricePerPiece'],
          });
        }
        if (!ok) allOk = false;
      }
      await refresh(force: true);
      if (!allOk) state = state.copyWith(error: 'Some prices failed to save');
      return allOk;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

// Providers
final garmentPricingRemoteDataSourceProvider = Provider<GarmentPricingRemoteDataSource>((ref) {
  return GarmentPricingRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final garmentPricingRepositoryProvider = Provider<GarmentPricingRepository>((ref) {
  return GarmentPricingRepositoryImpl(ref.watch(garmentPricingRemoteDataSourceProvider));
});

final garmentPricingControllerProvider = NotifierProvider<GarmentPricingController, GarmentPricingState>(() {
  return GarmentPricingController();
});
