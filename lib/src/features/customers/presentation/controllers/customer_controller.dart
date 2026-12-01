import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/customer_repository.dart';
import 'package:greenwashco_vendor/src/features/customers/data/repositories/customer_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/customers/data/datasources/customer_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/src/features/orders/presentation/controllers/orders_controller.dart';

class CustomerState {
  final bool isLoading;
  final List<dynamic> customers;
  final Map<String, dynamic> stats;
  final String searchQuery;
  final String? error;

  CustomerState({
    this.isLoading = false,
    this.customers = const [],
    this.stats = const <String, dynamic>{},
    this.searchQuery = '',
    this.error,
  });

  List<dynamic> get filteredCustomers {
    if (searchQuery.isEmpty) return customers;
    final query = searchQuery.toLowerCase().trim().replaceAll('#', '');
    final cleanQuery = query.replaceAll(RegExp(r'\s+'), '');

    return customers.where((c) {
      String getClean(dynamic val) =>
          (val ?? '').toString().toLowerCase().replaceAll(RegExp(r'\s+'), '').replaceAll('#', '');

      final name = (c['name'] ?? 'Guest Customer').toString().toLowerCase();
      final phone = getClean(c['phone']);
      final id = getClean(c['id'] ?? c['_id']);
      final email = getClean(c['email']);
      final address = (c['address'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
          phone.contains(cleanQuery) ||
          id.contains(cleanQuery) ||
          email.contains(cleanQuery) ||
          address.contains(query);
    }).toList();
  }

  static const _sentinel = Object();

  CustomerState copyWith({
    bool? isLoading,
    List<dynamic>? customers,
    Map<String, dynamic>? stats,
    String? searchQuery,
    Object? error = _sentinel,
  }) {
    return CustomerState(
      isLoading: isLoading ?? this.isLoading,
      customers: customers ?? this.customers,
      stats: stats ?? this.stats,
      searchQuery: searchQuery ?? this.searchQuery,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class CustomerController extends Notifier<CustomerState> {
  late CustomerRepository _repository;

  @override
  CustomerState build() {
    _repository = ref.watch(customerRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return CustomerState();
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _repository.getCustomers();
      final customers = (result['customers'] as List?) ?? [];
      final rawStats = result['stats'];
      final stats = rawStats is Map
          ? Map<String, dynamic>.from(rawStats)
          : <String, dynamic>{};
      state = state.copyWith(isLoading: false, customers: customers, stats: stats);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<bool> addCustomer(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.addManualCustomer(data);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false);
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<Map<String, dynamic>> fetchHistory(String customerId) async {
    return await _repository.getCustomerOrders(customerId);
  }

  Future<List<dynamic>> fetchSubscriptions(String customerId) async {
    return await _repository.getCustomerSubscriptions(customerId);
  }

  Future<bool> settleDue(String customerId, double amount) async {
    state = state.copyWith(isLoading: true);
    final success = await _repository.settleCustomerDue(customerId, amount);
    if (success) {
      await refresh(force: true);
    } else {
      state = state.copyWith(isLoading: false);
    }
    return success;
  }

  Future<Map<String, dynamic>> fetchDueInvoice(String customerId, {String type = 'due'}) async {
    return await _repository.getDueOrdersForCustomer(customerId, type: type);
  }

  Future<bool> createOrder(Map<String, dynamic> data) async {
    final success = await _repository.createOrder(data);
    if (success) {
      refresh(force: true);
      // Also refresh the orders list so the new order appears immediately
      // in the orders view and triggers the new-order notification check.
      ref.read(ordersControllerProvider.notifier).refresh();
    }
    return success;
  }

  Future<bool> createSubscription(Map<String, dynamic> data) async {
    final success = await _repository.createSubscription(data);
    if (success) {
      refresh(force: true);
      ref.read(ordersControllerProvider.notifier).refresh();
    }
    return success;
  }

  Future<bool> updateCustomer(String id, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.updateManualCustomer(id, data);
      if (success) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false);
      }
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

// Providers
final customerRemoteDataSourceProvider = Provider<CustomerRemoteDataSource>((ref) {
  return CustomerRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepositoryImpl(ref.watch(customerRemoteDataSourceProvider));
});

final customerControllerProvider = NotifierProvider<CustomerController, CustomerState>(() {
  return CustomerController();
});
