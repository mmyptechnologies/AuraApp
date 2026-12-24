import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuraUser {
  const AuraUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.isGuest,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String displayName;
  final bool isGuest;
  final DateTime createdAt;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Λ';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  AuraUser copyWith({
    String? displayName,
    String? email,
  }) {
    return AuraUser(
      id: id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      isGuest: isGuest,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'isGuest': isGuest,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AuraUser.fromJson(Map<String, dynamic> json) => AuraUser(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        isGuest: json['isGuest'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AuthResult {
  const AuthResult._({this.user, this.error});

  factory AuthResult.success(AuraUser user) => AuthResult._(user: user);
  factory AuthResult.failure(String message) => AuthResult._(error: message);

  final AuraUser? user;
  final String? error;
  bool get isSuccess => user != null;
}

/// Pluggable authentication contract so Firebase Auth (project
/// `aura-mind-body-2026`) or Supabase can replace the local-first adapter
/// without modifying any UI code.
abstract class AuthRepository {
  Future<AuraUser?> restoreSession();
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  });
  Future<AuthResult> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  });
  Future<AuthResult> continueAsGuest();
  Future<AuthResult> sendPasswordReset(String email);
  Future<AuraUser> updateDisplayName(AuraUser user, String newName);
  Future<void> signOut();
  Future<void> deleteAccount(AuraUser user);
}

class LocalAuthRepository implements AuthRepository {
  static const _kSessionKey = 'aura_v2_auth_session';
  static const _kAccountsKey = 'aura_v2_auth_accounts';

  @override
  Future<AuraUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AuraUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _loadAccounts(SharedPreferences prefs) async {
    final raw = prefs.getString(_kAccountsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  String _obfuscate(String input) => base64Encode(utf8.encode('aura::$input'));

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normEmail = email.trim().toLowerCase();
    if (!normEmail.contains('@') || !normEmail.contains('.')) {
      return AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return AuthResult.failure('Password must be at least 6 characters.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAccounts(prefs);
    final record = accounts[normEmail] as Map<String, dynamic>?;
    if (record == null) {
      return AuthResult.failure(
        'No account found for this email. Create an account to get started.',
      );
    }
    if (record['pass'] != _obfuscate(password)) {
      return AuthResult.failure('Incorrect password. Please try again.');
    }
    final user = AuraUser.fromJson(record['user'] as Map<String, dynamic>);
    await prefs.setString(_kSessionKey, jsonEncode(user.toJson()));
    return AuthResult.success(user);
  }

  @override
  Future<AuthResult> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final cleanName = displayName.trim();
    final normEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      return AuthResult.failure('Enter your name (at least 2 characters).');
    }
    if (!normEmail.contains('@') || !normEmail.contains('.')) {
      return AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return AuthResult.failure('Password must be at least 6 characters.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAccounts(prefs);
    if (accounts.containsKey(normEmail)) {
      return AuthResult.failure(
        'An account already exists with this email. Sign in instead.',
      );
    }

    final user = AuraUser(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      email: normEmail,
      displayName: cleanName,
      isGuest: false,
      createdAt: DateTime.now(),
    );
    accounts[normEmail] = {
      'pass': _obfuscate(password),
      'user': user.toJson(),
    };
    await prefs.setString(_kAccountsKey, jsonEncode(accounts));
    await prefs.setString(_kSessionKey, jsonEncode(user.toJson()));
    return AuthResult.success(user);
  }

  @override
  Future<AuthResult> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    final guest = AuraUser(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      email: 'guest@aura.local',
      displayName: 'Guest',
      isGuest: true,
      createdAt: DateTime.now(),
    );
    await prefs.setString(_kSessionKey, jsonEncode(guest.toJson()));
    return AuthResult.success(guest);
  }

  @override
  Future<AuthResult> sendPasswordReset(String email) async {
    final normEmail = email.trim().toLowerCase();
    if (!normEmail.contains('@') || !normEmail.contains('.')) {
      return AuthResult.failure('Enter a valid email address.');
    }
    return AuthResult.success(
      AuraUser(
        id: 'reset',
        email: normEmail,
        displayName: '',
        isGuest: true,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<AuraUser> updateDisplayName(AuraUser user, String newName) async {
    final updated = user.copyWith(displayName: newName.trim());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionKey, jsonEncode(updated.toJson()));
    if (!user.isGuest) {
      final accounts = await _loadAccounts(prefs);
      final record = accounts[user.email] as Map<String, dynamic>?;
      if (record != null) {
        record['user'] = updated.toJson();
        accounts[user.email] = record;
        await prefs.setString(_kAccountsKey, jsonEncode(accounts));
      }
    }
    return updated;
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionKey);
  }

  @override
  Future<void> deleteAccount(AuraUser user) async {
    final prefs = await SharedPreferences.getInstance();
    if (!user.isGuest) {
      final accounts = await _loadAccounts(prefs);
      accounts.remove(user.email);
      await prefs.setString(_kAccountsKey, jsonEncode(accounts));
    }
    await prefs.remove(_kSessionKey);
  }
}

class AuthState {
  const AuthState({
    required this.initialized,
    required this.isBusy,
    this.user,
    this.errorMessage,
  });

  final bool initialized;
  final bool isBusy;
  final AuraUser? user;
  final String? errorMessage;

  bool get isSignedIn => user != null;

  AuthState copyWith({
    bool? initialized,
    bool? isBusy,
    AuraUser? user,
    bool clearUser = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      initialized: initialized ?? this.initialized,
      isBusy: isBusy ?? this.isBusy,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return LocalAuthRepository();
});

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthState(initialized: false, isBusy: false);
  }

  Future<void> _restore() async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.restoreSession();
    state = state.copyWith(initialized: true, user: user);
  }

  Future<bool> signIn(String email, String password) async {
    state = state.copyWith(isBusy: true, clearError: true);
    final res = await ref.read(authRepositoryProvider).signInWithEmail(
          email: email,
          password: password,
        );
    if (res.isSuccess) {
      state = state.copyWith(
        initialized: true,
        isBusy: false,
        user: res.user,
        clearError: true,
      );
      return true;
    }
    state = state.copyWith(isBusy: false, errorMessage: res.error);
    return false;
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    final res = await ref.read(authRepositoryProvider).registerWithEmail(
          displayName: displayName,
          email: email,
          password: password,
        );
    if (res.isSuccess) {
      state = state.copyWith(
        initialized: true,
        isBusy: false,
        user: res.user,
        clearError: true,
      );
      return true;
    }
    state = state.copyWith(isBusy: false, errorMessage: res.error);
    return false;
  }

  Future<void> continueAsGuest() async {
    state = state.copyWith(isBusy: true, clearError: true);
    final res = await ref.read(authRepositoryProvider).continueAsGuest();
    state = state.copyWith(
      initialized: true,
      isBusy: false,
      user: res.user,
    );
  }

  Future<String?> sendPasswordReset(String email) async {
    final res = await ref.read(authRepositoryProvider).sendPasswordReset(email);
    return res.isSuccess ? null : res.error;
  }

  Future<void> updateDisplayName(String newName) async {
    final current = state.user;
    if (current == null || newName.trim().length < 2) return;
    final updated = await ref
        .read(authRepositoryProvider)
        .updateDisplayName(current, newName);
    state = state.copyWith(user: updated);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = state.copyWith(clearUser: true, clearError: true);
  }

  Future<void> deleteAccount() async {
    final current = state.user;
    if (current == null) return;
    await ref.read(authRepositoryProvider).deleteAccount(current);
    state = state.copyWith(clearUser: true, clearError: true);
  }
}
