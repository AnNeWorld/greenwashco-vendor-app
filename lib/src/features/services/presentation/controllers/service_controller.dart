import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/service_repository.dart';
import 'package:greenwashco_vendor/src/features/services/data/repositories/service_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/services/data/datasources/service_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class ProductState {
  final bool isLoading;
  final List<dynamic> products;
  final List<dynamic> filteredProducts;
  final List<dynamic> categories;
  final String? error;

  ProductState({
    this.isLoading = false,
    this.products = const [],
    this.filteredProducts = const [],
    this.categories = const [],
    this.error,
  });

  static const _sentinel = Object();

  ProductState copyWith({
    bool? isLoading,
    List<dynamic>? products,
    List<dynamic>? filteredProducts,
    List<dynamic>? categories,
    Object? error = _sentinel,
  }) {
    return ProductState(
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
      filteredProducts: filteredProducts ?? this.filteredProducts,
      categories: categories ?? this.categories,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class ServiceController extends Notifier<ProductState> {
  late ServiceRepository _repository;

  @override
  ProductState build() {
    _repository = ref.watch(productRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return ProductState();
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final products = await _repository.getProducts();
      final categories = await _repository.getCategories();
      state = state.copyWith(
        isLoading: false,
        products: products,
        filteredProducts: products,
        categories: categories,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String query) {
    if (query.isEmpty) {
      state = state.copyWith(filteredProducts: state.products);
      return;
    }

    final filtered = state.products.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      return name.contains(query.toLowerCase());
    }).toList();

    state = state.copyWith(filteredProducts: filtered);
  }

  Future<bool> addProduct(Map<String, dynamic> data, {File? image}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.createProduct(data, image: image);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to add product');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> editProduct(String id, Map<String, dynamic> data, {File? image}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.updateProduct(id, data, image: image);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to update product');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.deleteProduct(id);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false, error: 'Failed to delete product');
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

// Providers
final productRemoteDataSourceProvider = Provider<ProductRemoteDataSource>((ref) {
  return ProductRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final productRepositoryProvider = Provider<ServiceRepository>((ref) {
  return ServiceRepositoryImpl(ref.watch(productRemoteDataSourceProvider));
});

final serviceControllerProvider = NotifierProvider<ServiceController, ProductState>(() {
  return ServiceController();
});
