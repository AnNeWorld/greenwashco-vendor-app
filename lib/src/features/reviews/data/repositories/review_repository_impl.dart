import '../../domain/repositories/review_repository.dart';
import 'package:greenwashco_vendor/src/features/reviews/data/datasources/review_remote_datasource.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  final ReviewRemoteDataSource _remoteDataSource;

  ReviewRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> getReviewsData() {
    return _remoteDataSource.getReviewsData();
  }
}
