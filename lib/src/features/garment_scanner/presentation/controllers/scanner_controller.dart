import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class ScannerState {
  final List<Map<String, dynamic>> taggedGarments;
  final bool isSubmitting;
  final bool isSuccess;
  final String? error;

  const ScannerState({
    this.taggedGarments = const [],
    this.isSubmitting = false,
    this.isSuccess = false,
    this.error,
  });

  ScannerState copyWith({
    List<Map<String, dynamic>>? taggedGarments,
    bool? isSubmitting,
    bool? isSuccess,
    String? error,
  }) =>
      ScannerState(
        taggedGarments: taggedGarments ?? this.taggedGarments,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        isSuccess: isSuccess ?? this.isSuccess,
        error: error,
      );
}

class ScannerController extends Notifier<ScannerState> {
  late ApiClient _api;

  @override
  ScannerState build() {
    _api = ref.watch(apiClientProvider);
    return const ScannerState();
  }

  void addGarment(Map<String, dynamic> garment) {
    state = state.copyWith(
      taggedGarments: [...state.taggedGarments, garment],
      isSuccess: false,
    );
  }

  void removeGarment(int index) {
    final updated = List<Map<String, dynamic>>.from(state.taggedGarments)..removeAt(index);
    state = state.copyWith(taggedGarments: updated);
  }

  void reset() {
    state = const ScannerState();
  }

  Future<void> submitTags(String orderId) async {
    if (state.taggedGarments.isEmpty) return;
    state = state.copyWith(isSubmitting: true, error: null);
    try {
      await _api.post('/api/garments/bulk-tag', data: {
        'orderId': orderId,
        'garments': state.taggedGarments,
      });
      state = state.copyWith(isSubmitting: false, isSuccess: true, taggedGarments: []);
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    }
  }
}

final scannerControllerProvider = NotifierProvider<ScannerController, ScannerState>(() {
  return ScannerController();
});
