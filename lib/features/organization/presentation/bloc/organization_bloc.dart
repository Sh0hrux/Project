import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/features/organization/domain/entities/organization.dart';
import 'package:startup_app/features/organization/domain/repositories/organization_repository.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_event.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_state.dart';

export 'organization_event.dart';
export 'organization_state.dart';

class OrganizationBloc extends Bloc<OrganizationEvent, OrganizationState> {
  final OrganizationRepository organizationRepository;
  final OrganizationStorage organizationStorage;
  final SessionManager? sessionManager;
  final VoidCallback? onOrganizationChanged;

  OrganizationBloc({
    required this.organizationRepository,
    required this.organizationStorage,
    this.sessionManager,
    this.onOrganizationChanged,
  }) : super(const OrganizationState()) {
    on<LoadOrganizationsEvent>(_onLoadOrganizations);
    on<SelectOrganizationEvent>(_onSelectOrganization);
    on<ClearOrganizationEvent>(_onClearOrganization);
    on<ResetOrganizationsEvent>(_onResetOrganizations);
  }

  Future<void> _onLoadOrganizations(
    LoadOrganizationsEvent event,
    Emitter<OrganizationState> emit,
  ) async {
    emit(state.copyWith(status: OrganizationStatus.loading, clearError: true));
    try {
      final organizations = await organizationRepository.getOrganizations();
      final savedId = await organizationStorage.getOrganizationId();

      Organization? selected;
      if (savedId != null && savedId.isNotEmpty) {
        for (final org in organizations) {
          if (org.id == savedId) {
            selected = org;
            break;
          }
        }
        if (selected == null) {
          await organizationStorage.clear();
          sessionManager?.advanceEpoch(
            "Saqlangan tashkilot ruxsat etilgan ro'yxatda topilmadi",
          );
          onOrganizationChanged?.call();
        } else {
          try {
            selected =
                await organizationRepository.switchOrganization(selected.id);
          } on Failure catch (e) {
            if (e.statusCode == 403 || e.statusCode == 404) {
              await organizationStorage.clear();
              selected = null;
              sessionManager?.advanceEpoch(
                'Saqlangan tashkilotga server ruxsati bekor qilingan',
              );
              onOrganizationChanged?.call();
            } else {
              rethrow;
            }
          }
        }
      }

      emit(
        state.copyWith(
          status: OrganizationStatus.loaded,
          organizations: organizations,
          selectedOrganization: selected,
          clearSelected: selected == null,
        ),
      );
    } on Failure catch (e) {
      if (e.statusCode == 403) {
        await organizationStorage.clear();
        sessionManager?.advanceEpoch('Tashkilotga kirish rad etildi');
        onOrganizationChanged?.call();
      }
      emit(
        state.copyWith(
          status: OrganizationStatus.failure,
          errorMessage: e.message,
          clearSelected: e.statusCode == 403,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: OrganizationStatus.failure,
          errorMessage: 'Tashkilotlarni yuklashda xatolik yuz berdi',
        ),
      );
    }
  }

  Future<void> _onSelectOrganization(
    SelectOrganizationEvent event,
    Emitter<OrganizationState> emit,
  ) async {
    final isAllowed = state.organizations.any(
      (org) => org.id == event.organization.id,
    );
    if (!isAllowed) {
      emit(
        state.copyWith(
          status: OrganizationStatus.failure,
          errorMessage: "Ruxsat berilmagan tashkilotni tanlab bo'lmaydi",
        ),
      );
      event.completer?.complete(false);
      return;
    }

    final previousId = state.selectedOrganization?.id;
    late final Organization switchedOrg;
    try {
      switchedOrg = await organizationRepository.switchOrganization(
        event.organization.id,
      );
    } on Failure catch (e) {
      emit(
        state.copyWith(
          status: OrganizationStatus.failure,
          errorMessage: e.message,
        ),
      );
      event.completer?.complete(false);
      return;
    } catch (_) {
      emit(
        state.copyWith(
          status: OrganizationStatus.failure,
          errorMessage: 'Tashkilotni almashtirishda xatolik yuz berdi',
        ),
      );
      event.completer?.complete(false);
      return;
    }

    try {
      await organizationStorage.saveOrganizationId(switchedOrg.id);
    } catch (_) {
      emit(
        state.copyWith(
          status: OrganizationStatus.failure,
          errorMessage: 'Tashkilotni saqlashda xatolik yuz berdi',
        ),
      );
      event.completer?.complete(false);
      return;
    }

    if (previousId != switchedOrg.id) {
      sessionManager?.advanceEpoch('Tashkilot tanlandi yoki almashtirildi');
      onOrganizationChanged?.call();
    }

    emit(
      state.copyWith(
        status: OrganizationStatus.loaded,
        selectedOrganization: switchedOrg,
        clearError: true,
      ),
    );
    event.completer?.complete(true);
  }

  Future<void> _onClearOrganization(
    ClearOrganizationEvent event,
    Emitter<OrganizationState> emit,
  ) async {
    await organizationStorage.clear();
    sessionManager?.advanceEpoch('Tashkilot tanlovi tozalandi');
    onOrganizationChanged?.call();
    emit(state.copyWith(clearSelected: true));
  }

  Future<void> _onResetOrganizations(
    ResetOrganizationsEvent event,
    Emitter<OrganizationState> emit,
  ) async {
    await organizationStorage.clear();
    emit(const OrganizationState());
  }
}
