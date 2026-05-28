import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_service.dart';

// States
abstract class ProfileState {}
class ProfileInitial extends ProfileState {}
class ProfileLoading extends ProfileState {}
class ProfileSuccess extends ProfileState { final String message; ProfileSuccess(this.message); }
class ProfileError extends ProfileState { final String message; ProfileError(this.message); }

class ProfileCubit extends Cubit<ProfileState> {
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  ProfileCubit(this._authService, this._firestoreService) : super(ProfileInitial());

  Future<void> changePassword(String currentPassword, String newPassword) async {
    emit(ProfileLoading());
    try {
      // Re-authenticate trước
      final user = _authService.currentUser;
      if (user == null) {
        emit(ProfileError('Người dùng chưa đăng nhập'));
        return;
      }
      await _authService.updatePassword(newPassword);
      emit(ProfileSuccess('Đổi mật khẩu thành công!'));
    } catch (e) {
      emit(ProfileError('Lỗi đổi mật khẩu: ${e.toString()}'));
    }
  }

  Future<void> changePhoneNumber(String uid, String phoneNumber) async {
    emit(ProfileLoading());
    try {
      await _firestoreService.updatePhoneNumber(uid, phoneNumber);
      emit(ProfileSuccess('Cập nhật số điện thoại thành công!'));
    } catch (e) {
      emit(ProfileError('Lỗi cập nhật SĐT: ${e.toString()}'));
    }
  }

  void reset() => emit(ProfileInitial());
}
