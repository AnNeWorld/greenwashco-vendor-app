import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class BagState {
  final List<dynamic> bags;
  final bool isLoading;
  final String? error;

  const BagState({this.bags = const [], this.isLoading = false, this.error});

  BagState copyWith({List<dynamic>? bags, bool? isLoading, String? error}) =>
      BagState(
        bags: bags ?? this.bags,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class BagController extends Notifier<BagState> {
  late ApiClient _api;

  @override
  BagState build() {
    _api = ref.watch(apiClientProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => fetchBags());
    return const BagState();
  }

  Future<void> fetchBags() async {
    state = state.copyWith(isLoading: true);
    try {
      final res = await _api.get('/api/garment-bags');
      final data = (res['data'] as List?) ?? [];
      state = state.copyWith(bags: data, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateBagCount(String customerId, int issued, int returned) async {
    try {
      await _api.put('/api/garment-bags/$customerId', data: {
        'bagsIssued': issued,
        'bagsReturned': returned,
        'bagsOutstanding': issued - returned,
      });
      await fetchBags();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final bagControllerProvider = NotifierProvider<BagController, BagState>(() {
  return BagController();
});
