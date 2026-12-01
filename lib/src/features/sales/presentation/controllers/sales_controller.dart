import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/sales_repository.dart';
import 'package:greenwashco_vendor/src/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/sales/data/datasources/sales_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class SalesState {
  final bool isLoading;
  final Map<String, dynamic> stats;
  final List<dynamic> banks;
  final List<dynamic> cashDeposits;
  final List<dynamic> cashLedger;
  final double cashInHand;
  final String selectedRange;
  final DateTimeRange? customDateRange;
  final List<dynamic> payoutHistory;
  final Map<String, dynamic> payoutPagination;
  final String? error;

  SalesState({
    this.isLoading = false,
    this.stats = const {},
    this.banks = const [],
    this.cashDeposits = const [],
    this.cashLedger = const [],
    this.cashInHand = 0.0,
    this.selectedRange = 'this_month',
    this.customDateRange,
    this.payoutHistory = const [],
    this.payoutPagination = const {},
    this.error
  });

  static const _sentinel = Object();

  SalesState copyWith({
    bool? isLoading,
    Map<String, dynamic>? stats,
    List<dynamic>? banks,
    List<dynamic>? cashDeposits,
    List<dynamic>? cashLedger,
    double? cashInHand,
    String? selectedRange,
    Object? customDateRange = _sentinel,
    List<dynamic>? payoutHistory,
    Map<String, dynamic>? payoutPagination,
    Object? error = _sentinel
  }) {
    return SalesState(
      isLoading: isLoading ?? this.isLoading,
      stats: stats ?? this.stats,
      banks: banks ?? this.banks,
      cashDeposits: cashDeposits ?? this.cashDeposits,
      cashLedger: cashLedger ?? this.cashLedger,
      cashInHand: cashInHand ?? this.cashInHand,
      selectedRange: selectedRange ?? this.selectedRange,
      customDateRange: identical(customDateRange, _sentinel) ? this.customDateRange : customDateRange as DateTimeRange?,
      payoutHistory: payoutHistory ?? this.payoutHistory,
      payoutPagination: payoutPagination ?? this.payoutPagination,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class SalesController extends Notifier<SalesState> {
  late SalesRepository _repository;

  @override
  SalesState build() {
    _repository = ref.watch(salesRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return SalesState();
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final startDate = state.customDateRange != null
          ? '${state.customDateRange!.start.year}-${state.customDateRange!.start.month.toString().padLeft(2, '0')}-${state.customDateRange!.start.day.toString().padLeft(2, '0')}'
          : null;
      final endDate = state.customDateRange != null
          ? '${state.customDateRange!.end.year}-${state.customDateRange!.end.month.toString().padLeft(2, '0')}-${state.customDateRange!.end.day.toString().padLeft(2, '0')}'
          : null;

      final results = await Future.wait([
        _repository.getRevenueStats(range: state.selectedRange, startDate: startDate, endDate: endDate),
        _repository.getDeliveryIncome(),
        _repository.getBanks(),
        _repository.getCashDeposits(),
        _repository.getCashLedger(),
        _repository.getPayoutHistory(),
      ]);

      final rawStats = results[0] as Map<String, dynamic>;
      final rawDelivery = results[1] as Map<String, dynamic>;
      final banks = results[2] as List<dynamic>;
      final cashData = results[3] as Map<String, dynamic>;
      final ledgerData = results[4] as Map<String, dynamic>;
      final payoutData = results[5] as Map<String, dynamic>;

      final stats = rawStats['stats'] ?? rawStats['data'] ?? rawStats;
      final delivery = rawDelivery['stats'] ?? rawDelivery['data'] ?? rawDelivery;
      final cashDeposits = cashData['data'] as List<dynamic>? ?? [];
      final cashInHand = (cashData['cashInHand'] as num?)?.toDouble() ?? 0.0;
      final cashLedger = ledgerData['data'] as List<dynamic>? ?? [];
      final payoutHistory = payoutData['data'] as List<dynamic>? ?? [];
      final payoutPagination = payoutData['pagination'] as Map<String, dynamic>? ?? {};

      final mergedStats = {
        if (stats is Map<String, dynamic>) ...stats,
        if (delivery is Map<String, dynamic>) ...delivery,
      };

      state = state.copyWith(
        isLoading: false,
        stats: mergedStats,
        banks: banks,
        cashDeposits: cashDeposits,
        cashLedger: cashLedger,
        cashInHand: cashInHand,
        payoutHistory: payoutHistory,
        payoutPagination: payoutPagination,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateRange(String range, {DateTimeRange? customDateRange}) async {
    state = state.copyWith(
      selectedRange: range,
      customDateRange: customDateRange,
    );
    await refresh();
  }

  Future<void> fetchBanks() async {
    try {
      final banks = await _repository.getBanks();
      state = state.copyWith(banks: banks);
    } catch (e) {
      // Handle silently or update error
    }
  }

  Future<bool> addBank(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.addBank(data);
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

  Future<bool> setDefaultBank(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.setDefaultBank(id);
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

  Future<bool> deleteBank(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.deleteBank(id);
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

  Future<bool> requestPayout(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final success = await _repository.requestPayout(data);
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

  Future<Map<String, dynamic>> requestCashDeposit(double amount, String note) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _repository.requestCashDeposit(amount, note);
      if (response['success'] == true) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false);
      }
      return response;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> requestOnlineCashDeposit(double amount, String note) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _repository.requestOnlineCashDeposit(amount, note);
      if (response['success'] == true) {
        // Will refresh after razorpay completes
        state = state.copyWith(isLoading: false);
      } else {
        state = state.copyWith(isLoading: false);
      }
      return response;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> verifyOnlineCashDeposit(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _repository.verifyOnlineCashDeposit(data);
      if (response['success'] == true) {
        await refresh(force: true);
      } else {
        state = state.copyWith(isLoading: false);
      }
      return response;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return {'success': false, 'message': e.toString()};
    }
  }
}

// Providers
final salesRemoteDataSourceProvider = Provider<SalesRemoteDataSource>((ref) {
  return SalesRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepositoryImpl(ref.watch(salesRemoteDataSourceProvider));
});

final salesControllerProvider = NotifierProvider<SalesController, SalesState>(() {
  return SalesController();
});
