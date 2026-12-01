import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class CapacityState {
  final double usedKg;
  final double maxKg;
  final int machineCount;
  final bool isLoading;
  final String? error;

  const CapacityState({
    this.usedKg = 0,
    this.maxKg = 50,
    this.machineCount = 1,
    this.isLoading = false,
    this.error,
  });

  double get usagePercent => maxKg > 0 ? (usedKg / maxKg).clamp(0.0, 1.0) : 0;

  CapacityState copyWith({
    double? usedKg,
    double? maxKg,
    int? machineCount,
    bool? isLoading,
    String? error,
  }) =>
      CapacityState(
        usedKg: usedKg ?? this.usedKg,
        maxKg: maxKg ?? this.maxKg,
        machineCount: machineCount ?? this.machineCount,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class CapacityController extends Notifier<CapacityState> {
  late ApiClient _api;

  @override
  CapacityState build() {
    _api = ref.watch(apiClientProvider);
    return const CapacityState();
  }

  Future<void> fetchCapacity() async {
    state = state.copyWith(isLoading: true);
    try {
      final res = await _api.get('/api/retailer/capacity');
      final data = res['data'] as Map? ?? {};
      state = state.copyWith(
        usedKg: (data['usedKgToday'] ?? 0).toDouble(),
        maxKg: (data['processingCapacityKgPerDay'] ?? 50).toDouble(),
        machineCount: data['machineCount'] ?? 1,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateCapacity(double maxKg, int machineCount) async {
    try {
      await _api.put('/api/retailer/capacity', data: {
        'processingCapacityKgPerDay': maxKg,
        'machineCount': machineCount,
      });
      state = state.copyWith(maxKg: maxKg, machineCount: machineCount);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final capacityControllerProvider = NotifierProvider<CapacityController, CapacityState>(() {
  return CapacityController();
});
