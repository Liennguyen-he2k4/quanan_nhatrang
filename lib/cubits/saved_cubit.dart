import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/restaurant.dart';
import '../services/firestore_service.dart';
import 'auth_cubit.dart';

abstract class SavedState {}
class SavedInitial extends SavedState {}
class SavedLoading extends SavedState {}
class SavedLoaded extends SavedState {
  final List<Restaurant> savedRestaurants;
  SavedLoaded(this.savedRestaurants);
}
class SavedError extends SavedState {
  final String message;
  SavedError(this.message);
}

class SavedCubit extends Cubit<SavedState> {
  final FirestoreService _firestoreService;
  final AuthCubit _authCubit;

  SavedCubit(this._firestoreService, this._authCubit) : super(SavedInitial());

  Future<void> loadSavedRestaurants(List<String> savedIds) async {
    if (savedIds.isEmpty) {
      emit(SavedLoaded([]));
      return;
    }
    emit(SavedLoading());
    try {
      final restaurants = await _firestoreService.getSavedRestaurants(savedIds);
      emit(SavedLoaded(restaurants));
    } catch (e) {
      emit(SavedError(e.toString()));
    }
  }

  Future<void> toggleSaved(String uid, String restaurantId, bool isSaved, List<String> currentSavedIds) async {
    try {
      await _firestoreService.toggleSavedRestaurant(uid, restaurantId, isSaved);
      
      // Update local state
      List<String> updatedIds = List.from(currentSavedIds);
      if (isSaved) {
        updatedIds.add(restaurantId);
      } else {
        updatedIds.remove(restaurantId);
      }

      // Đồng bộ danh sách savedRestaurants trong AuthCubit
      _authCubit.updateSavedRestaurants(updatedIds);

      loadSavedRestaurants(updatedIds);
    } catch (e) {
      emit(SavedError("Không thể cập nhật danh sách đã lưu"));
    }
  }
}
