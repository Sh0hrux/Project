import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:startup_app/features/profile/presentation/bloc/profile_event.dart';
import 'package:startup_app/features/profile/presentation/bloc/profile_state.dart';

export 'profile_event.dart';
export 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository profileRepository;
  int _generation = 0;

  ProfileBloc({required this.profileRepository}) : super(const ProfileState()) {
    on<LoadProfileEvent>(_onLoadProfile);
    on<UpdateProfileEvent>(_onUpdateProfile);
    on<ResetProfileEvent>(_onResetProfile);
  }

  void _onResetProfile(
    ResetProfileEvent event,
    Emitter<ProfileState> emit,
  ) {
    _generation++;
    emit(const ProfileState());
  }

  Future<void> _onLoadProfile(
    LoadProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final requestGen = ++_generation;
    emit(state.copyWith(status: ProfileStatus.loading, clearError: true));
    try {
      final profile = await profileRepository.getProfile();
      if (requestGen != _generation) {
        return;
      }
      emit(state.copyWith(status: ProfileStatus.loaded, profile: profile));
    } on Failure catch (e) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: 'Profil ma\'lumotlarini yuklashda xatolik yuz berdi',
        ),
      );
    }
  }

  Future<void> _onUpdateProfile(
    UpdateProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final requestGen = _generation;
    emit(state.copyWith(status: ProfileStatus.updating, clearError: true));
    try {
      final updatedProfile =
          await profileRepository.updateProfile(name: event.name);
      if (requestGen != _generation) {
        return;
      }
      final current = state.profile;
      final merged = current != null
          ? updatedProfile.copyWith(
              role: updatedProfile.role ?? current.role,
              department: updatedProfile.department ?? current.department,
              organizationName:
                  updatedProfile.organizationName ?? current.organizationName,
              avatarUrl: updatedProfile.avatarUrl ?? current.avatarUrl,
            )
          : updatedProfile;
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: merged,
        ),
      );
    } on Failure catch (e) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: 'Profilni yangilashda xatolik yuz berdi',
        ),
      );
    }
  }
}
