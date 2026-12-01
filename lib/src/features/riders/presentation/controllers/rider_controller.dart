import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/rider_repository.dart';
import 'package:greenwashco_vendor/src/features/riders/data/repositories/rider_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/riders/data/datasources/rider_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class RiderState {
  final List<dynamic> riders;
  final bool isLoading;
  final String? error;
  final dynamic rawResponse;

  RiderState({
    this.riders = const [], 
    this.isLoading = false, 
    this.error,
    this.rawResponse,
  });

  static const _sentinel = Object();

  RiderState copyWith({
    List<dynamic>? riders, 
    bool? isLoading, 
    Object? error = _sentinel,
    Object? rawResponse = _sentinel,
  }) {
    return RiderState(
      riders: riders ?? this.riders,
      isLoading: isLoading ?? this.isLoading,
      error: identical(error, _sentinel) ? this.error : error as String?,
      rawResponse: identical(rawResponse, _sentinel) ? this.rawResponse : rawResponse,
    );
  }
}

class RiderController extends Notifier<RiderState> {
  late RiderRepository _repository;

  @override
  RiderState build() {
    _repository = ref.watch(riderRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return RiderState();
  }

  Future<void> refresh({bool force = false}) async {
    if (!force && state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null, rawResponse: null);
    try {
      final riders = await _repository.getRiders();
      state = state.copyWith(
        riders: riders,
        isLoading: false,
        rawResponse: riders,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        rawResponse: e.toString(),
      );
    }
  }

  Future<bool> createRider(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true);
    final success = await _repository.createRider(data);
    if (success) {
      await refresh(force: true);
    } else {
      state = state.copyWith(isLoading: false);
    }
    return success;
  }

  Future<bool> updateRider(String id, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true);
    final success = await _repository.updateRider(id, data);
    if (success) {
      await refresh(force: true);
    } else {
      state = state.copyWith(isLoading: false);
    }
    return success;
  }

  Future<bool> deleteRider(String id) async {
    state = state.copyWith(isLoading: true);
    final success = await _repository.deleteRider(id);
    if (success) {
      await refresh(force: true);
    } else {
      state = state.copyWith(isLoading: false);
    }
    return success;
  }

  Future<void> toggleStatus(String id, String status) async {
    final success = await _repository.updateRiderStatus(id, status);
    if (success) {
      await refresh();
    }
  }
}

// Providers
final riderRemoteDataSourceProvider = Provider<RiderRemoteDataSource>((ref) {
  return RiderRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final riderRepositoryProvider = Provider<RiderRepository>((ref) {
  return RiderRepositoryImpl(ref.watch(riderRemoteDataSourceProvider));
});

final riderControllerProvider = NotifierProvider<RiderController, RiderState>(() {
  return RiderController();
});
