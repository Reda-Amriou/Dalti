import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/prefs.dart';
import '../data/models.dart';
import '../data/remote.dart';

/// Who is using the app: session (phone, name, Supabase profile) and role.
class AuthState {
  final bool loggedIn;
  final String userName;
  final String phone;
  final String? profileId; // Supabase profile id (null when offline)
  final UserRole? role;
  final String managedEstId; // establishment managed by a provider

  const AuthState({
    this.loggedIn = false,
    this.userName = '',
    this.phone = '',
    this.profileId,
    this.role,
    this.managedEstId = 'e1',
  });

  String get displayName => userName.isEmpty ? 'Client Dalti' : userName;
  String get firstName => displayName.split(' ').first;

  AuthState copyWith({
    bool? loggedIn,
    String? userName,
    String? phone,
    String? profileId,
    UserRole? role,
    bool clearRole = false,
    String? managedEstId,
  }) =>
      AuthState(
        loggedIn: loggedIn ?? this.loggedIn,
        userName: userName ?? this.userName,
        phone: phone ?? this.phone,
        profileId: profileId ?? this.profileId,
        role: clearRole ? null : (role ?? this.role),
        managedEstId: managedEstId ?? this.managedEstId,
      );
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({this.prefs, this.remote}) : super(_restore(prefs));

  final LocalPrefs? prefs;
  final DaltiRemote? remote;

  static AuthState _restore(LocalPrefs? p) {
    if (p == null || p.phone == null) return const AuthState();
    return AuthState(
      loggedIn: true,
      phone: p.phone!,
      userName: p.fullName ?? '',
      profileId: p.profileId,
      managedEstId: p.managedEstablishment ?? 'e1',
      role: switch (p.role) {
        'client' => UserRole.client,
        'provider' => UserRole.provider,
        _ => null,
      },
    );
  }

  /// Sign up / sign in with the phone number (the SMS code is checked by the
  /// OTP screen). Online, the profile is created or found in Supabase.
  Future<void> login(String name, String phone) async {
    var s = AuthState(
      loggedIn: true,
      phone: phone,
      userName: name.trim(),
      managedEstId: state.managedEstId,
    );
    emit(s);
    if (remote != null) {
      try {
        final p = await remote!.upsertProfile(phone, s.userName);
        s = s.copyWith(profileId: p.id, userName: p.fullName);
        emit(s);
      } on RemoteError {
        // offline: the profile will be created at the next connection
      }
    }
    await prefs?.saveSession(
        profileId: s.profileId, fullName: s.userName, phone: s.phone);
  }

  /// Makes sure the user has a Supabase profile (returns its id).
  Future<String?> ensureProfile() async {
    if (!state.loggedIn) return null;
    if (state.profileId != null || remote == null) return state.profileId;
    try {
      final p = await remote!.upsertProfile(state.phone, state.userName);
      emit(state.copyWith(profileId: p.id, userName: p.fullName));
      await prefs?.saveSession(
          profileId: p.id, fullName: p.fullName, phone: state.phone);
    } on RemoteError {
      // still offline
    }
    return state.profileId;
  }

  Future<void> chooseRole(UserRole r, {String? estId}) async {
    emit(state.copyWith(role: r, managedEstId: estId));
    await prefs?.saveRole(r.name, managedEstablishment: estId);
    final id = state.profileId;
    if (remote != null && id != null) {
      try {
        await remote!.setRole(id, r.name, establishmentId: estId);
      } on RemoteError {
        // kept locally anyway
      }
    }
  }

  void switchRole() {
    prefs?.saveRole(null);
    emit(state.copyWith(clearRole: true));
  }

  Future<void> logout() async {
    await prefs?.clearSession();
    emit(AuthState(managedEstId: state.managedEstId));
  }
}
