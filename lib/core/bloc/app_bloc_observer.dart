import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';

BlocObserver? buildAppBlocObserver({required bool isReleaseMode}) {
  return isReleaseMode ? null : AppBlocObserver();
}

class AppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    if (kDebugMode) {
      final current = SensitiveDataMasker.maskText(change.currentState.toString());
      final next = SensitiveDataMasker.maskText(change.nextState.toString());
      debugPrint('[Bloc Change] ${bloc.runtimeType}: $current -> $next');
    }
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    if (kDebugMode) {
      final maskedError = SensitiveDataMasker.maskText(error.toString());
      debugPrint('[Bloc Error] ${bloc.runtimeType}: $maskedError');
    }
  }

  @override
  void onTransition(Bloc bloc, Transition transition) {
    super.onTransition(bloc, transition);
    if (kDebugMode) {
      final event = SensitiveDataMasker.maskText(transition.event.toString());
      final next = SensitiveDataMasker.maskText(transition.nextState.toString());
      debugPrint('[Bloc Transition] ${bloc.runtimeType}: $event -> $next');
    }
  }
}
