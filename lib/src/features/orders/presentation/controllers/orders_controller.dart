import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import '../../domain/repositories/order_repository.dart';
import '../../data/repositories/order_repository_impl.dart';
import '../../data/datasources/order_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/core/network/socket_service.dart';
import '../../../riders/domain/repositories/rider_repository.dart';
import '../../../riders/presentation/controllers/rider_controller.dart';
import 'package:greenwashco_vendor/core/notifications/notification_manager.dart';

class OrdersState {
  final bool isLoading;
  final List<dynamic> orders;
  final Map<String, dynamic> stats;
  final String selectedFilter;
  final String statusFilter;
  final String searchQuery;
  final bool isAutoProcessActive;
  final dynamic newOrderForPopup;
  final String? statusUpdateMessage;
  final String? error;

  OrdersState({
    this.isLoading = false,
    this.orders = const [],
    this.stats = const {},
    this.selectedFilter = 'All',
    this.statusFilter = 'All',
    this.searchQuery = '',
    this.isAutoProcessActive = false,
    this.newOrderForPopup,
    this.statusUpdateMessage,
    this.error,
  });

  OrdersState copyWith({
    bool? isLoading,
    List<dynamic>? orders,
    Map<String, dynamic>? stats,
    String? selectedFilter,
    String? statusFilter,
    String? searchQuery,
    bool? isAutoProcessActive,
    dynamic newOrderForPopup = _sentinel,
    String? statusUpdateMessage = _sentinel_msg,
    Object? error = _sentinel,
  }) {
    return OrdersState(
      isLoading: isLoading ?? this.isLoading,
      orders: orders ?? this.orders,
      stats: stats ?? this.stats,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      statusFilter: statusFilter ?? this.statusFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      isAutoProcessActive: isAutoProcessActive ?? this.isAutoProcessActive,
      newOrderForPopup: identical(newOrderForPopup, _sentinel)
          ? this.newOrderForPopup
          : newOrderForPopup,
      statusUpdateMessage: identical(statusUpdateMessage, _sentinel_msg)
          ? this.statusUpdateMessage
          : statusUpdateMessage,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }

  static const _sentinel = Object();
  static const _sentinel_msg = 'SENTINEL_MSG';
}

class OrdersController extends Notifier<OrdersState> {
  late OrderRepository _repository;
  late SocketService _socketService;
  late RiderRepository _riderRepository;
  Timer? _autoProcessTimer;
  bool _hasLoadedOnce = false; // guards _checkForOrderChanges on first load

  @override
  OrdersState build() {
    _repository = ref.watch(orderRepositoryProvider);
    _socketService = ref.watch(socketServiceProvider);
    _riderRepository = ref.watch(riderRepositoryProvider);

    _socketService.onOrderUpdate((data) {
      debugPrint('🔔 Order update received: $data');
      if (!state.isLoading) refresh();
    });

    _socketService.onNewOrder((data) {
      debugPrint('🔔 New order received via socket: $data');
      // Refresh to get the fully-populated order from the API.
      // _checkForOrderChanges will show the popup with real customer/product data.
      if (!state.isLoading) refresh();
    });

    // Fallback polling every 60 s in case socket events or FCM are missed
    final pollTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!state.isLoading) refresh();
    });

    ref.onDispose(() {
      _autoProcessTimer?.cancel();
      pollTimer.cancel();
      _socketService.offOrderUpdate();
      _socketService.offNewOrder();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Join the socket room immediately — don't wait for the API call.
      final authState = ref.read(authControllerProvider);
      if (authState.status == AuthStatus.authenticated &&
          authState.user != null) {
        _socketService.joinRetailerRoom(authState.user!.id.toString());
      }
      refresh();
      // Auto-process is OFF by default. User can enable via the bolt button.
    });

    return OrdersState();
  }

  Future<void> refresh() async {
    // Ensure we are in the retailer room before — and after — the API call.
    final authState = ref.read(authControllerProvider);
    if (authState.status == AuthStatus.authenticated &&
        authState.user != null) {
      _socketService.joinRetailerRoom(authState.user!.id.toString());
    }

    if (state.isLoading) return; // prevent duplicate concurrent refreshes
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.getOrders();
      final newOrders = (data['orders'] as List?) ?? [];

      // Check for changes (new orders or status updates)
      _checkForOrderChanges(newOrders);

      _hasLoadedOnce = true;
      state = state.copyWith(
        isLoading: false,
        orders: newOrders,
        stats: const {}, // stats are computed locally in the UI
        error: null,
      );
    } catch (e) {
      debugPrint('❌ Orders refresh error: $e');
      // Keep existing orders in UI on error — only update error message
      state = state.copyWith(
        isLoading: false,
        error: state.orders.isEmpty ? e.toString() : null,
      );
    }
  }

  Future<bool> updateStatus(String orderId, String status) async {
    final sanitizedId = orderId.trim();
    final success = await _repository.updateOrderStatus(sanitizedId, status);
    if (success) refresh();
    return success;
  }

  Future<bool> assignRider(String orderId, String riderId) async {
    final sanitizedId = orderId.trim();
    final success = await _repository.assignRider(sanitizedId, riderId);
    if (success) refresh();
    return success;
  }

  Future<List<dynamic>> fetchRiders() async {
    return _riderRepository.getRiders();
  }

  void setFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  void setStatusFilter(String filter) {
    state = state.copyWith(statusFilter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleAutoProcess() {
    final newState = !state.isAutoProcessActive;
    state = state.copyWith(isAutoProcessActive: newState);

    if (newState) {
      _startAutoProcess();
      _processBulk(isManual: true); // Initial run
    } else {
      _autoProcessTimer?.cancel();
    }
  }

  void _startAutoProcess() {
    _autoProcessTimer?.cancel();
    _autoProcessTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _processBulk();
    });
  }

  Future<void> _processBulk({bool isManual = false}) async {
    // Skip if orders haven't loaded yet (prevents spamming on startup)
    if (state.isLoading) return;

    // 1. Attempt server-side bulk process
    int serverProcessed = 0;
    try {
      final response = await _repository.bulkProcessOrders();
      serverProcessed = response['processed'] ?? 0;
      final message = response['message'];

      if (isManual && message != null) {
        state = state.copyWith(statusUpdateMessage: message.toString());
        Future.delayed(const Duration(seconds: 3), () {
          if (ref.mounted) state = state.copyWith(statusUpdateMessage: null);
        });
      }

      if (serverProcessed > 0) {
        debugPrint('🤖 Server-side auto-processed $serverProcessed orders');
        refresh();
        return;
      }
    } catch (e) {
      // If we're offline, stop the timer to avoid endless log spam
      final errStr = e.toString();
      if (errStr.contains('No internet') || errStr.contains('connection')) {
        debugPrint('⚠️ Auto-process skipped: offline ($errStr)');
        _autoProcessTimer?.cancel();
        _autoProcessTimer = null;
        state = state.copyWith(isAutoProcessActive: false);
        return;
      }
      debugPrint('Bulk endpoint message: $e');
    }

    // 2. Client-side fallback: process pending orders locally
    if (state.orders.isNotEmpty) {
      final pendingOrders = state.orders.where((order) {
        final status = (order['status'] ?? 'PENDING').toString().toUpperCase();
        return status == 'PENDING';
      }).toList();

      if (pendingOrders.isNotEmpty) {
        debugPrint(
          '🤖 Client-side auto-processing ${pendingOrders.length} pending orders...',
        );
        int successCount = 0;

        for (final order in pendingOrders.take(3)) {
          final id = (order['_id'] ?? order['id']).toString();
          final sanitizedId = id.replaceAll('#', '').trim();
          try {
            final success = await _repository.updateOrderStatus(
              sanitizedId,
              'Accepted',
            );
            if (success) successCount++;
          } catch (e) {
            debugPrint('Failed to auto-accept order $sanitizedId: $e');
          }
        }

        if (successCount > 0) {
          debugPrint(
            '✅ Successfully auto-accepted $successCount orders locally',
          );
          refresh();
        }
      }
    }
  }

  void _checkForOrderChanges(List<dynamic> newOrders) {
    if (!_hasLoadedOnce) return; // Don't notify before the first load completes

    final oldOrdersMap = {
      for (var o in state.orders) (o['_id'] ?? o['id']).toString(): o,
    };

    for (final order in newOrders) {
      final id = (order['_id'] ?? order['id']).toString();
      final shortId = id.substring(id.length > 8 ? id.length - 8 : 0);
      final oldOrder = oldOrdersMap[id];

      if (oldOrder == null) {
        // NEW ORDER detected
        // Trigger Notification with Bell Sound
        NotificationManager.showCustomNotification(
          'New Order Received! 🛍️',
          'Order #$shortId is waiting for your confirmation.',
        );

        state = state.copyWith(newOrderForPopup: order);
        Future.delayed(const Duration(seconds: 8), () {
          if (ref.mounted) state = state.copyWith(newOrderForPopup: null);
        });
        break; // Only show one popup at a time
      } else {
        // Status Update detected
        final oldStatus = (oldOrder['status'] ?? '').toString().toUpperCase();
        final newStatus = (order['status'] ?? '').toString().toUpperCase();
        if (oldStatus != newStatus) {
          // Trigger Notification for Rider Assignment
          if (newStatus == 'RIDER ASSIGNED') {
            NotificationManager.showCustomNotification(
              'Rider Assigned! 🚴',
              'A rider has been assigned to Order #$shortId.',
            );
          }

          state = state.copyWith(
            statusUpdateMessage: 'Order #$shortId status updated to $newStatus',
          );
          Future.delayed(const Duration(seconds: 2), () {
            if (ref.mounted) state = state.copyWith(statusUpdateMessage: null);
          });
        }
      }
    }
  }
}

// Providers
final orderRemoteDataSourceProvider = Provider<OrderRemoteDataSource>((ref) {
  return OrderRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepositoryImpl(ref.watch(orderRemoteDataSourceProvider));
});

final ordersControllerProvider =
    NotifierProvider<OrdersController, OrdersState>(() {
      return OrdersController();
    });
