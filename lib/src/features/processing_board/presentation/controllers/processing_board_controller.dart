import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class ProcessingBoardState {
  final List<dynamic> items;
  final List<dynamic> pausedItems;
  final bool isLoading;
  final String? error;
  final String selectedFilter;
  final String searchQuery;
  final List<String> availableSlots;
  final DateTime selectedDate;
  final String? rawResponse;
  final Set<String> preppedItemIds;

  ProcessingBoardState({
    this.items = const [],
    this.pausedItems = const [],
    this.isLoading = false,
    this.error,
    this.selectedFilter = 'ALL',
    this.searchQuery = '',
    this.availableSlots = const [],
    this.rawResponse,
    this.preppedItemIds = const {},
    DateTime? selectedDate,
  }) : selectedDate = selectedDate ?? DateTime.now().add(const Duration(days: 1));

  ProcessingBoardState copyWith({
    List<dynamic>? items,
    List<dynamic>? pausedItems,
    bool? isLoading,
    Object? error = _sentinel,
    String? selectedFilter,
    String? searchQuery,
    List<String>? availableSlots,
    String? rawResponse,
    DateTime? selectedDate,
    Set<String>? preppedItemIds,
  }) {
    return ProcessingBoardState(
      items: items ?? this.items,
      pausedItems: pausedItems ?? this.pausedItems,
      isLoading: isLoading ?? this.isLoading,
      error: identical(error, _sentinel) ? this.error : error as String?,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      availableSlots: availableSlots ?? this.availableSlots,
      rawResponse: rawResponse ?? this.rawResponse,
      selectedDate: selectedDate ?? this.selectedDate,
      preppedItemIds: preppedItemIds ?? this.preppedItemIds,
    );
  }

  static const _sentinel = Object();
}




class ProcessingBoardController extends Notifier<ProcessingBoardState> {
  @override
  ProcessingBoardState build() {
    // Initial fetch is handled here
    Future.microtask(() => refresh());
    return ProcessingBoardState();
  }

  ApiClient get _apiClient => ref.read(apiClientProvider);

  Future<void> refresh() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Create a UTC midnight date to ensure we hit the correct 24h window on the backend
      final dateUtc = DateTime.utc(state.selectedDate.year, state.selectedDate.month, state.selectedDate.day);
      final dateStr = dateUtc.toIso8601String(); // Results in YYYY-MM-DDT00:00:00.000Z
      
      final response = await _apiClient.get(
        '/api/orders/processing-board',
        queryParameters: {'date': dateStr},
      );
      
      // Aggressive list discovery
      List<dynamic> allItems = [];
      if (response is List) {
        allItems = response;
      } else if (response is Map) {
        final data = response['data'] ?? response;
        if (data is List) {
          allItems = data;
        } else if (data is Map) {
          // Check for split active/paused structure seen in debug logs
          final activeList = data['active'];
          final pausedList = data['paused'];
          
          if (activeList is List || pausedList is List) {
            allItems = [
              ...(activeList is List ? activeList : []),
              ...(pausedList is List ? pausedList : []),
            ];
          } else {
            allItems = data['prepList'] ?? data['items'] ?? data['data'] ?? [];
          }
        }
      }

      final active = allItems.where((i) {
        if (i == null) return false;
        final status = i['status']?.toString().toUpperCase();
        return status != 'PAUSED' && status != 'VACATION';
      }).toList();

      final paused = allItems.where((i) {
        if (i == null) return false;
        final status = i['status']?.toString().toUpperCase();
        return status == 'PAUSED' || status == 'VACATION';
      }).toList();

      // Aggressive slot extraction with all known variations
      final slots = allItems
          .map((i) {
            final s = i['slot'] ?? i['shiftSlot'] ?? i['deliverySlot'] ?? i['shift'] ?? i['delivery_slot'] ?? i['time_slot'] ?? '';
            return s.toString().trim();
          })
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
      slots.sort();
      
      // Diagnostic log for slots
      print('ProcessingBoard: Found ${slots.length} slots: $slots');

      state = state.copyWith(
        isLoading: false, 
        items: active, 
        pausedItems: paused, 
        availableSlots: slots,
        rawResponse: allItems.isEmpty ? response.toString() : null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }




  void setFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setDate(DateTime date) {
    if (state.selectedDate != date) {
      state = state.copyWith(selectedDate: date, preppedItemIds: {});
      refresh();
    }
  }

  void togglePrepped(String id) {
    final newPrepped = Set<String>.from(state.preppedItemIds);
    if (newPrepped.contains(id)) {
      newPrepped.remove(id);
    } else {
      newPrepped.add(id);
    }
    state = state.copyWith(preppedItemIds: newPrepped);
  }
}


final processingBoardControllerProvider = NotifierProvider<ProcessingBoardController, ProcessingBoardState>(() {
  return ProcessingBoardController();
});
