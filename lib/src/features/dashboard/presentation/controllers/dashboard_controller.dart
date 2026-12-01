import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/dashboard_repository.dart';
import 'package:greenwashco_vendor/src/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/dashboard/data/datasources/dashboard_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/core/notifications/notification_manager.dart';

class DashboardState {
  final bool isLoading;
  final bool isShopOpen;
  final bool isUpdatingStatus;
  final double totalSales;
  final int totalOrders;
  final int activeProducts;
  final int totalCustomers;
  final double deliveryIncome;
  final List<dynamic> activities;
  final List<dynamic> chartData;
  final String? error;

  DashboardState({
    this.isLoading = false,
    this.isShopOpen = true,
    this.isUpdatingStatus = false,
    this.totalSales = 0.0,
    this.totalOrders = 0,
    this.activeProducts = 0,
    this.totalCustomers = 0,
    this.deliveryIncome = 0.0,
    this.activities = const [],
    this.chartData = const [],
    this.error,
  });

  // Use a sentinel to allow explicitly clearing `error` back to null.
  // Without this, `copyWith(error: null)` would keep the old error forever.
  static const _clearError = Object();

  DashboardState copyWith({
    bool? isLoading,
    bool? isShopOpen,
    bool? isUpdatingStatus,
    double? totalSales,
    int? totalOrders,
    int? activeProducts,
    int? totalCustomers,
    double? deliveryIncome,
    List<dynamic>? activities,
    List<dynamic>? chartData,
    Object? error = _clearError,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      isShopOpen: isShopOpen ?? this.isShopOpen,
      isUpdatingStatus: isUpdatingStatus ?? this.isUpdatingStatus,
      totalSales: totalSales ?? this.totalSales,
      totalOrders: totalOrders ?? this.totalOrders,
      activeProducts: activeProducts ?? this.activeProducts,
      totalCustomers: totalCustomers ?? this.totalCustomers,
      deliveryIncome: deliveryIncome ?? this.deliveryIncome,
      activities: activities ?? this.activities,
      chartData: chartData ?? this.chartData,
      // If caller passed nothing, keep existing. If passed null explicitly, clear it.
      error: identical(error, _clearError) ? this.error : error as String?,
    );
  }
}

class DashboardController extends Notifier<DashboardState> {
  late DashboardRepository _repository;

  @override
  DashboardState build() {
    _repository = ref.watch(dashboardRepositoryProvider);
    // Use addPostFrameCallback instead of Future.microtask to avoid triggering
    // a state update during the build phase, which can cause rebuild loops
    // that fire rapid repeated network calls racing each other.
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return DashboardState();
  }

  Future<void> refresh() async {
    // Explicitly clear any previous error so the error screen dismisses
    // when the user hits "Try Again" and data loads successfully.
    state = state.copyWith(isLoading: true, error: null as String?);
    try {
      final data = await _repository.getDashboardStats();
      if (data.isNotEmpty) {
        // Handle cases where stats might be nested or flat in the 'data' object
        final stats = data.containsKey('stats') ? data['stats'] : data;
        
        List<dynamic> fetchedActivities = data['recentActivities'] ?? [];

        state = state.copyWith(
          isLoading: false,
          totalSales: (stats['totalRevenue'] as num?)?.toDouble() ?? (stats['totalSales'] as num?)?.toDouble() ?? 0.0,
          totalOrders: (stats['totalOrders'] as num?)?.toInt() ?? 0,
          activeProducts: (stats['activeProducts'] as num?)?.toInt() ?? 0,
          totalCustomers: (stats['totalCustomers'] as num?)?.toInt() ?? 0,
          deliveryIncome: (stats['totalDeliveryIncome'] as num?)?.toDouble() ?? 
                         (stats['deliveryIncome'] as num?)?.toDouble() ?? 
                         (stats['deliveryRevenue'] as num?)?.toDouble() ?? 
                         (stats['totalDeliveryRevenue'] as num?)?.toDouble() ?? 
                         (stats['delivery_income'] as num?)?.toDouble() ?? 0.0,
          isShopOpen: stats['isShopActive'] ?? true,
          activities: fetchedActivities,
          chartData: (data['chartData'] as List?)?.isNotEmpty == true 
            ? data['chartData'] 
            : [
                {'name': 'Mon', 'sales': 0},
                {'name': 'Tue', 'sales': 0},
                {'name': 'Wed', 'sales': 0},
                {'name': 'Thu', 'sales': 0},
                {'name': 'Fri', 'sales': 0},
                {'name': 'Sat', 'sales': 0},
                {'name': 'Sun', 'sales': 0},
              ],
        );
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> toggleShopStatus() async {
    state = state.copyWith(isUpdatingStatus: true);
    try {
      final newStatus = await _repository.toggleShopStatus();
      
      // Trigger Notification with Bell Sound
      NotificationManager.showCustomNotification(
        newStatus ? 'Shop is now OPEN! 🏪' : 'Shop is now CLOSED! 🔒',
        newStatus 
            ? 'Customers can now place orders from your shop.' 
            : 'Your shop is now hidden from customers.',
      );

      state = state.copyWith(isShopOpen: newStatus, isUpdatingStatus: false);
      return true;
    } catch (e) {
      state = state.copyWith(isUpdatingStatus: false, error: e.toString());
      return false;
    }
  }

  void removeActivity(dynamic activity) {
    final updated = List<dynamic>.from(state.activities)..remove(activity);
    state = state.copyWith(activities: updated);
  }
}

// Providers
final dashboardRemoteDataSourceProvider = Provider<DashboardRemoteDataSource>((ref) {
  return DashboardRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(ref.watch(dashboardRemoteDataSourceProvider));
});

final dashboardControllerProvider = NotifierProvider<DashboardController, DashboardState>(() {
  return DashboardController();
});
