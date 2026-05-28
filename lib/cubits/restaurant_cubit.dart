import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/restaurant.dart';
import '../services/firestore_service.dart';

abstract class RestaurantState {}
class RestaurantInitial extends RestaurantState {}
class RestaurantLoading extends RestaurantState {}
class RestaurantLoaded extends RestaurantState {
  final List<Restaurant> restaurants;
  RestaurantLoaded(this.restaurants);
}
class RestaurantError extends RestaurantState {
  final String message;
  RestaurantError(this.message);
}

class RestaurantCubit extends Cubit<RestaurantState> {
  final FirestoreService _firestoreService;

  RestaurantCubit(this._firestoreService) : super(RestaurantInitial());

  List<Restaurant> _allRestaurants = [];

  Future<void> loadRestaurants() async {
    emit(RestaurantLoading());
    try {
      _allRestaurants = await _firestoreService.getRestaurants();
      emit(RestaurantLoaded(_allRestaurants));
    } catch (e) {
      emit(RestaurantError(e.toString()));
    }
  }
  
  void filterRestaurants(String query) {
    if (query.isEmpty) {
      emit(RestaurantLoaded(_allRestaurants));
      return;
    }
    
    final filtered = _allRestaurants.where((r) {
      final nameLower = r.name.toLowerCase();
      final queryLower = query.toLowerCase();
      // Tìm theo tên hoặc món ăn trong thực đơn
      bool matchName = nameLower.contains(queryLower);
      bool matchMenu = r.menuItems.any((item) => item.name.toLowerCase().contains(queryLower));
      return matchName || matchMenu;
    }).toList();
    
    emit(RestaurantLoaded(filtered));
  }
}
