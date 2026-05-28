import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/user_model.dart';
import '../services/firebase_auth_service.dart';

abstract class AuthState {}
class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class Authenticated extends AuthState {
  final UserModel user;
  Authenticated(this.user);
}
class Unauthenticated extends AuthState {}
class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}

class AuthCubit extends Cubit<AuthState> {
  final FirebaseAuthService _authService;

  AuthCubit(this._authService) : super(AuthInitial()) {
    _checkCurrentUser();
  }

  void _checkCurrentUser() {
    final firebaseUser = _authService.currentUser;
    if (firebaseUser == null) {
      emit(Unauthenticated());
    } else {
      emit(Unauthenticated()); // Firebase Auth stream sẽ cập nhật trạng thái khi cần
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(AuthLoading());
    try {
      final user = await _authService.signInWithEmailAndPassword(email, password);
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(AuthError('Không thể đăng nhập. Vui lòng kiểm tra lại thông tin.'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signUp(String email, String password, String displayName) async {
    emit(AuthLoading());
    try {
      final user = await _authService.createUserWithEmailAndPassword(
        email: email, 
        password: password, 
        displayName: displayName,
      );
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(AuthError('Không thể tạo tài khoản.'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  /// Cập nhật danh sách savedRestaurants trong state local
  void updateSavedRestaurants(List<String> updatedIds) {
    final currentState = state;
    if (currentState is Authenticated) {
      final updatedUser = currentState.user.copyWith(savedRestaurants: updatedIds);
      emit(Authenticated(updatedUser));
    }
  }

  Future<void> signOut() async {
    emit(AuthLoading());
    await _authService.signOut();
    emit(Unauthenticated());
  }
}
