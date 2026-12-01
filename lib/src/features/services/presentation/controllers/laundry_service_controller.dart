import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/laundry_service_repository.dart';
import 'package:greenwashco_vendor/src/features/services/data/repositories/laundry_service_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/services/data/datasources/laundry_service_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class LaundryServiceState {
  final bool isLoading;
  final List<dynamic> services;
  final List<dynamic> filteredServices;
  final List<dynamic> categories;
  final String? error;

  LaundryServiceState({
    this.isLoading = false,
    this.services = const [],
    this.filteredServices = const [],
    this.categories = const [],
    this.error,
  });

  static const _sentinel = Object();

  LaundryServiceState copyWith({
    bool? isLoading,
    List<dynamic>? services,
    List<dynamic>? filteredServices,
    List<dynamic>? categories,
    Object? error = _sentinel,
  }) {
    return LaundryServiceState(
      isLoading: isLoading ?? this.isLoading,
      services: services ?? this.services,
      filteredServices: filteredServices ?? this.filteredServices,
      categories: categories ?? this.categories,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class LaundryServiceController extends Notifier<LaundryServiceState> {
  late LaundryServiceRepository _repository;

  @override
  LaundryServiceState build() {
    _repository = ref.watch(laundryServiceRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return LaundryServiceState();
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final services = await _repository.getServices();
      final categories = await _repository.getCategories();
      state = state.copyWith(
        isLoading: false,
        services: services,
        filteredServices: services,
        categories: categories,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String query) {
    if (query.isEmpty) {
      state = state.copyWith(filteredServices: state.services);
      return;
    }

    final filtered = state.services.where((s) {
      final name = (s['name'] ?? '').toString().toLowerCase();
      final type = (s['serviceType'] ?? '').toString().toLowerCase();
      return name.contains(query.toLowerCase()) || type.contains(query.toLowerCase());
    }).toList();

    state = state.copyWith(filteredServices: filtered);
  }

  Future<bool> addService(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.createService(data);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to add service');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> editService(String id, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.updateService(id, data);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to update service');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteService(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.deleteService(id);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to delete service');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

// Providers
final laundryServiceRemoteDataSourceProvider = Provider<LaundryServiceRemoteDataSource>((ref) {
  return LaundryServiceRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final laundryServiceRepositoryProvider = Provider<LaundryServiceRepository>((ref) {
  return LaundryServiceRepositoryImpl(ref.watch(laundryServiceRemoteDataSourceProvider));
});

final laundryServiceControllerProvider = NotifierProvider<LaundryServiceController, LaundryServiceState>(() {
  return LaundryServiceController();
});
