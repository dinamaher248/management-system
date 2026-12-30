import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/session_service.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repo;

  /// Who is signed in, shared with the rest of the app so the screens can
  /// show the role and hide what the accountant may not do.
  final SessionService _session;
  AuthCubit(this._repo, this._session) : super(AuthInitial());

  Future<void> login(String username, String password) async {
    emit(AuthLoading());
    try {
      final ok = await _repo.verifyCredentials(username, password);
      if (ok) {
        final user = await _repo.getUserByUsername(username);
        _session.signIn(user!);
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthError('Invalid username or password'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  void logout() {
    _session.signOut();
    emit(AuthUnauthenticated());
  }
}
