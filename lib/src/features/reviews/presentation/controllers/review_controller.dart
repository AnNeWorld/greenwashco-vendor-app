import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/review_repository.dart';
import 'package:greenwashco_vendor/src/features/reviews/data/repositories/review_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/reviews/data/datasources/review_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

class ReviewState {
  final List<dynamic> reviews;
  final double averageRating;
  final int totalReviews;
  final Map<String, dynamic> ratingBreakdown;
  final bool isLoading;
  final String selectedFilter;
  final String? error;

  ReviewState({
    this.reviews = const [],
    this.averageRating = 0.0,
    this.totalReviews = 0,
    this.ratingBreakdown = const {},
    this.isLoading = false,
    this.selectedFilter = 'All',
    this.error,
  });

  static const _sentinel = Object();

  ReviewState copyWith({
    List<dynamic>? reviews,
    double? averageRating,
    int? totalReviews,
    Map<String, dynamic>? ratingBreakdown,
    bool? isLoading,
    String? selectedFilter,
    Object? error = _sentinel,
  }) {
    return ReviewState(
      reviews: reviews ?? this.reviews,
      averageRating: averageRating ?? this.averageRating,
      totalReviews: totalReviews ?? this.totalReviews,
      ratingBreakdown: ratingBreakdown ?? this.ratingBreakdown,
      isLoading: isLoading ?? this.isLoading,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class ReviewController extends Notifier<ReviewState> {
  late ReviewRepository _repository;

  @override
  ReviewState build() {
    _repository = ref.watch(reviewRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return ReviewState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _repository.getReviewsData();
      final reviews = data['reviews'] as List? ?? [];
      
      // Calculate breakdown if not provided
      Map<String, dynamic> breakdown = data['ratingBreakdown'] ?? {};
      if (breakdown.isEmpty && reviews.isNotEmpty) {
        for (int i = 1; i <= 5; i++) {
          final count = reviews.where((r) => r['rating'] == i).length;
          breakdown[i.toString()] = (count / reviews.length * 100).toInt();
        }
      }

      double average = (data['averageRating'] as num?)?.toDouble() ?? 0.0;
      if (average == 0.0 && reviews.isNotEmpty) {
        final sum = reviews.fold<double>(0, (prev, curr) => prev + (curr['rating'] as num? ?? 0).toDouble());
        average = sum / reviews.length;
      }

      state = state.copyWith(
        isLoading: false,
        reviews: reviews,
        averageRating: average,
        totalReviews: (data['totalReviews'] as num?)?.toInt() ?? reviews.length,
        ratingBreakdown: breakdown,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }
}

// Providers
final reviewRemoteDataSourceProvider = Provider<ReviewRemoteDataSource>((ref) {
  return ReviewRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepositoryImpl(ref.watch(reviewRemoteDataSourceProvider));
});

final reviewControllerProvider = NotifierProvider<ReviewController, ReviewState>(() {
  return ReviewController();
});
