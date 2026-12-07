import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/auth_user.dart';
import '../../core/services/session_manager.dart';

/// App-wide auth state. Holds the current user (or null). The root widget
/// rebuilds on change to show login vs. the role shell.
class SessionCubit extends Cubit<AuthUser?> {
  SessionCubit(this._session) : super(_session.user);

  final SessionManager _session;

  Future<void> signIn(String token, AuthUser user) async {
    await _session.save(token, user);
    emit(user);
  }

  Future<void> signOut() async {
    await _session.clear();
    emit(null);
  }

  /// Re-emit the cached user (e.g. after a /auth/me refresh updated the wallet).
  void refresh() => emit(_session.user);
}
