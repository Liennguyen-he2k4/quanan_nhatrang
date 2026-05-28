import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../models/review.dart';
import '../services/firestore_service.dart';
import '../services/firebase_auth_service.dart';
import '../cubits/auth_cubit.dart';

// States
abstract class ReviewState {}
class ReviewInitial extends ReviewState {}
class ReviewLoading extends ReviewState {}
class ReviewLoaded extends ReviewState {
  final List<Review> reviews;
  ReviewLoaded(this.reviews);
}
class ReviewSubmitting extends ReviewState {
  final String message;
  ReviewSubmitting([this.message = 'Đang gửi đánh giá...']);
}
class ReviewSubmitted extends ReviewState {}
class ReviewError extends ReviewState {
  final String message;
  ReviewError(this.message);
}

class ReviewCubit extends Cubit<ReviewState> {
  final FirestoreService _firestoreService;
  final FirebaseAuthService _authService;
  final AuthCubit? _authCubit;
  String? _currentRestaurantId;

  ReviewCubit(this._firestoreService, this._authService, [this._authCubit])
      : super(ReviewInitial());

  Future<void> loadReviews(String restaurantId) async {
    _currentRestaurantId = restaurantId;
    emit(ReviewLoading());
    try {
      final reviews = await _firestoreService.getReviews(restaurantId);
      emit(ReviewLoaded(reviews));
    } catch (e) {
      emit(ReviewError(e.toString()));
    }
  }

  /// Chuyển ảnh thành base64 data URI để lưu trực tiếp vào Firestore
  Future<List<String>> _convertImagesToBase64(List<File> imageFiles) async {
    final List<String> dataUrls = [];
    for (final file in imageFiles) {
      try {
        final bytes = await file.readAsBytes();
        final base64Str = base64Encode(bytes);
        dataUrls.add('data:image/jpeg;base64,$base64Str');
      } catch (e) {
        debugPrint('Lỗi chuyển ảnh sang base64: $e');
      }
    }
    return dataUrls;
  }

  Future<void> submitReview({
    required String restaurantId,
    required String restaurantName,
    required String content,
    required double rating,
    List<File> imageFiles = const [],
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      emit(ReviewError('Bạn cần đăng nhập để đánh giá'));
      return;
    }

    // Lấy tên hiển thị từ AuthCubit (UserModel) thay vì Firebase Auth
    String displayName = 'Ẩn danh';
    if (_authCubit != null && _authCubit.state is Authenticated) {
      displayName = (_authCubit.state as Authenticated).user.displayName;
    }
    if (displayName.isEmpty) {
      displayName = user.email ?? 'Ẩn danh';
    }

    emit(ReviewSubmitting('Đang gửi đánh giá...'));
    try {
      final reviewId = const Uuid().v4();

      // Chuyển ảnh sang base64 nếu có
      List<String> imageUrls = [];
      if (imageFiles.isNotEmpty) {
        emit(ReviewSubmitting('Đang xử lý ảnh (${imageFiles.length} ảnh)...'));
        imageUrls = await _convertImagesToBase64(imageFiles);
      }

      final review = Review(
        id: reviewId,
        userId: user.uid,
        userName: displayName,
        restaurantId: restaurantId,
        restaurantName: restaurantName,
        content: content,
        rating: rating,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
      );
      await _firestoreService.addReview(review);
      emit(ReviewSubmitted());
      // Tải lại reviews sau khi submit thành công
      await loadReviews(restaurantId);
    } catch (e) {
      emit(ReviewError(e.toString()));
    }
  }

  Future<void> deleteReview(String reviewId, String restaurantId) async {
    try {
      await _firestoreService.deleteReview(reviewId, restaurantId);
      if (_currentRestaurantId != null) {
        await loadReviews(_currentRestaurantId!);
      }
    } catch (e) {
      emit(ReviewError(e.toString()));
    }
  }
}
