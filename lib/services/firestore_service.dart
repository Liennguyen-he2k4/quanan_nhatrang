import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/restaurant.dart';
import '../models/review.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Users ---
  Future<void> createUser(UserModel user) async {
    await _db.collection('users').doc(user.id).set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    var doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  Future<void> updatePhoneNumber(String uid, String phoneNumber) async {
    await _db.collection('users').doc(uid).update({'phoneNumber': phoneNumber});
  }

  Future<void> toggleSavedRestaurant(String uid, String restaurantId, bool isSaved) async {
    if (isSaved) {
      await _db.collection('users').doc(uid).update({
        'savedRestaurants': FieldValue.arrayUnion([restaurantId])
      });
    } else {
      await _db.collection('users').doc(uid).update({
        'savedRestaurants': FieldValue.arrayRemove([restaurantId])
      });
    }
  }

  // --- Restaurants ---
  Future<List<Restaurant>> getRestaurants() async {
    var snapshot = await _db.collection('restaurants').get();
    return snapshot.docs.map((doc) => Restaurant.fromMap(doc.data(), doc.id)).toList();
  }

  Future<Restaurant?> getRestaurant(String id) async {
    var doc = await _db.collection('restaurants').doc(id).get();
    if (doc.exists && doc.data() != null) {
      return Restaurant.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  Future<List<Restaurant>> getSavedRestaurants(List<String> savedIds) async {
    if (savedIds.isEmpty) return [];
    var snapshot = await _db.collection('restaurants').where(FieldPath.documentId, whereIn: savedIds).get();
    return snapshot.docs.map((doc) => Restaurant.fromMap(doc.data(), doc.id)).toList();
  }

  // --- Reviews ---
  // Lấy reviews theo quán ăn (không dùng orderBy để tránh cần composite index)
  Future<List<Review>> getReviews(String restaurantId) async {
    try {
      var snapshot = await _db
          .collection('reviews')
          .where('restaurantId', isEqualTo: restaurantId)
          .get();
      var reviews = snapshot.docs.map((doc) => Review.fromMap(doc.data(), doc.id)).toList();
      // Sắp xếp phía client thay vì Firestore (tránh composite index)
      reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reviews;
    } catch (e) {
      debugPrint('Lỗi getReviews: $e');
      return [];
    }
  }

  // Lấy reviews theo người dùng (cho lịch sử đánh giá)
  Future<List<Review>> getReviewsByUser(String userId) async {
    try {
      var snapshot = await _db
          .collection('reviews')
          .where('userId', isEqualTo: userId)
          .get();
      var reviews = snapshot.docs.map((doc) => Review.fromMap(doc.data(), doc.id)).toList();
      reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reviews;
    } catch (e) {
      debugPrint('Lỗi getReviewsByUser: $e');
      return [];
    }
  }

  Future<void> addReview(Review review) async {
    await _db.collection('reviews').doc(review.id).set(review.toMap());

    // Cập nhật rating trung bình của quán
    await _updateRestaurantRating(review.restaurantId);
  }

  Future<void> deleteReview(String reviewId, String restaurantId) async {
    await _db.collection('reviews').doc(reviewId).delete();

    // Cập nhật lại rating trung bình
    await _updateRestaurantRating(restaurantId);
  }

  Future<void> _updateRestaurantRating(String restaurantId) async {
    var reviewsSnapshot = await _db
        .collection('reviews')
        .where('restaurantId', isEqualTo: restaurantId)
        .get();

    if (reviewsSnapshot.docs.isEmpty) {
      await _db.collection('restaurants').doc(restaurantId).update({
        'rating': 0.0,
        'reviewCount': 0,
      });
      return;
    }

    double totalRating = 0;
    for (var doc in reviewsSnapshot.docs) {
      totalRating += (doc.data()['rating'] as num).toDouble();
    }
    double averageRating = totalRating / reviewsSnapshot.docs.length;
    await _db.collection('restaurants').doc(restaurantId).update({
      'rating': averageRating,
      'reviewCount': reviewsSnapshot.docs.length,
    });
  }
}
