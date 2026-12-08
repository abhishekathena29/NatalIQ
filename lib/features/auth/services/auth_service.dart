import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:natal_iq/core/services/local_notifications.dart';
import 'package:natal_iq/features/auth/models/onboarding_info.dart';
import 'package:natal_iq/features/community/services/community_service.dart';
import 'package:natal_iq/features/nap/services/nap_timer_service.dart';

/// Thrown by [AuthService] with a message that's already safe to show
/// directly in the login/signup forms.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

/// Firebase-backed auth + onboarding state. Auth itself lives in
/// FirebaseAuth; onboarding answers are mirrored to Firestore (`users/{uid}`)
/// so they survive reinstalls, with a shared_preferences cache so the UI has
/// something to show before the first Firestore read completes.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _kOnboardingCache = 'aanya.onboarding.cache.v1';

  fb.FirebaseAuth? _authOverride;
  FirebaseFirestore? _firestoreOverride;
  fb.User? _user;
  OnboardingInfo? _onboarding;
  StreamSubscription<fb.User?>? _authSub;

  // Resolved lazily (not as eager field initializers) so a test can call
  // [debugOverrideBackends] before Firebase is ever touched.
  fb.FirebaseAuth get _auth => _authOverride ?? fb.FirebaseAuth.instance;
  FirebaseFirestore get _firestore => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Swaps in fakes so tests don't need a real Firebase backend. Call before
  /// [init].
  @visibleForTesting
  void debugOverrideBackends({fb.FirebaseAuth? auth, FirebaseFirestore? firestore}) {
    if (auth != null) _authOverride = auth;
    if (firestore != null) _firestoreOverride = firestore;
  }

  bool get isLoggedIn => _user != null;
  String? get uid => _user?.uid;
  String? get email => _user?.email;
  OnboardingInfo? get onboarding => _onboarding;
  bool get hasOnboarded => _onboarding != null;

  /// Best-effort display name for attributing content (e.g. community posts)
  /// to the current user, falling back the same way Home's greeting does.
  String get displayName {
    final name = _onboarding?.name.trim();
    return (name != null && name.isNotEmpty) ? name : 'Member';
  }

  /// True when the signed-in user's profile couldn't be read (offline,
  /// Firestore error) and there was no local copy. In that state we do NOT
  /// know whether they've onboarded, so the onboarding screen shows a retry
  /// instead of the form (which would otherwise overwrite their profile).
  bool get profileLoadFailed => _profileLoadFailed;
  bool _profileLoadFailed = false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = _readCache(prefs);

    _user = _auth.currentUser;
    if (_user != null) {
      // Only trust a cache written for this same account.
      // (Caches from older builds have no uid; they were always cleared on
      // logout, so they belong to the signed-in user.)
      if (cached != null && (cached.uid == null || cached.uid == _user!.uid)) _onboarding = cached.info;
      await _loadOnboarding(_user!.uid);
    }

    _authSub = _auth.authStateChanges().listen((user) async {
      final previousUid = _user?.uid;
      _user = user;
      if (user != null) {
        if (user.uid != previousUid) {
          _onboarding = null;
          _profileLoadFailed = false;
        }
        await _loadOnboarding(user.uid);
      } else {
        _onboarding = null;
        _profileLoadFailed = false;
        try {
          final p = await SharedPreferences.getInstance();
          await p.remove(_kOnboardingCache);
        } catch (_) {}
      }
      notifyListeners();
    });
  }

  ({String? uid, OnboardingInfo info})? _readCache(SharedPreferences prefs) {
    final raw = prefs.getString(_kOnboardingCache);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final info = OnboardingInfo.tryFromJson(map);
      if (info == null) return null;
      return (uid: map['uid'] as String?, info: info);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String uid, OnboardingInfo info) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kOnboardingCache, jsonEncode({...info.toJson(), 'uid': uid}));
    } catch (_) {}
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) => _firestore.collection('users').doc(uid);

  /// Reads users/{uid}, distinguishing "doc missing" (→ needs onboarding)
  /// from "couldn't read" (→ [profileLoadFailed], unless we have a cache).
  Future<void> _loadOnboarding(String uid) async {
    DocumentSnapshot<Map<String, dynamic>>? doc;
    try {
      doc = await _userDoc(uid).get().timeout(const Duration(seconds: 10));
    } catch (_) {
      try {
        doc = await _userDoc(uid).get(const GetOptions(source: Source.cache));
      } catch (_) {
        doc = null;
      }
    }
    if (_user?.uid != uid) return; // Signed out / switched while loading.

    if (doc == null) {
      // Read failed. Keep a cached profile if we have one; otherwise we
      // genuinely don't know, so flag it rather than assume "new user".
      _profileLoadFailed = _onboarding == null;
      return;
    }

    _profileLoadFailed = false;
    final data = doc.data();
    final info = OnboardingInfo.tryFromJson(data);
    _onboarding = info;
    if (info == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_kOnboardingCache);
      } catch (_) {}
      return;
    }
    await _writeCache(uid, info);
    if (data != null && !OnboardingInfo.hasStoredDueDate(data)) {
      // Legacy doc (week only): pin the derived due date once so the week
      // advances from now on.
      try {
        await _userDoc(uid)
            .set({'dueDate': OnboardingInfo.formatDate(info.dueDate), 'pregnancyWeek': info.pregnancyWeek}, SetOptions(merge: true))
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        // Best effort; we'll try again on the next load.
      }
    }
  }

  /// Retries loading the profile after [profileLoadFailed].
  Future<void> retryProfileLoad() async {
    final uid = _user?.uid;
    if (uid == null) return;
    await _loadOnboarding(uid);
    notifyListeners();
  }

  String _friendlyError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with that email.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  static const _timeout = Duration(seconds: 20);
  static const _genericError = 'Something went wrong. Please try again.';
  static const _networkError = 'No internet connection. Please try again.';

  Future<void> logIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password).timeout(_timeout);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyError(e));
    } on TimeoutException {
      throw AuthException(_networkError);
    } catch (_) {
      throw AuthException(_genericError);
    }
  }

  Future<void> signUp(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password).timeout(_timeout);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyError(e));
    } on TimeoutException {
      throw AuthException(_networkError);
    } catch (_) {
      throw AuthException(_genericError);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email).timeout(_timeout);
    } on fb.FirebaseAuthException catch (e) {
      // Don't reveal whether an account exists for this email.
      if (e.code == 'user-not-found') return;
      throw AuthException(_friendlyError(e));
    } on TimeoutException {
      throw AuthException(_networkError);
    } catch (_) {
      throw AuthException(_genericError);
    }
  }

  /// Saves onboarding answers. Throws [AuthException] with a friendly message
  /// on failure (including a 15s timeout).
  Future<void> completeOnboarding(OnboardingInfo info) async {
    final uid = _user?.uid;
    if (uid == null) throw AuthException('You were signed out. Please log in again.');
    try {
      await _userDoc(uid).set(info.toJson(), SetOptions(merge: true)).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw AuthException("Couldn't reach the server. Check your connection and try again.");
    } catch (_) {
      throw AuthException("Couldn't save your answers. Please try again.");
    }
    _onboarding = info;
    _profileLoadFailed = false;
    await _writeCache(uid, info);
    notifyListeners();
  }

  /// Changes the due date (and therefore the current week everywhere).
  Future<void> updateDueDate(DateTime dueDate) async {
    final uid = _user?.uid;
    final current = _onboarding;
    if (uid == null || current == null) throw AuthException('Please log in again.');
    final updated = current.copyWith(dueDate: dueDate);
    try {
      await _userDoc(uid)
          .set({'dueDate': OnboardingInfo.formatDate(updated.dueDate), 'pregnancyWeek': updated.pregnancyWeek}, SetOptions(merge: true))
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw AuthException("Couldn't reach the server. Check your connection and try again.");
    } catch (_) {
      throw AuthException("Couldn't save your due date. Please try again.");
    }
    _onboarding = updated;
    await _writeCache(uid, updated);
    notifyListeners();
  }

  /// Clears everything this app stored on the device so the next account
  /// signed in here starts fresh. Never throws.
  Future<void> _wipeLocalData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}
    try {
      await LocalNotifications.instance.cancelAll();
    } catch (_) {}
    try {
      await NapTimerService.instance.resetInMemory();
    } catch (_) {}
  }

  Future<void> logOut() async {
    await _auth.signOut();
    await _wipeLocalData();
  }

  /// Permanently deletes the account: re-authenticates with [password],
  /// removes community content, the users/{uid} doc and the Firebase Auth
  /// user, then wipes local data. The auth state change routes to /login.
  /// Throws [AuthException] with a user-facing message; nothing irreversible
  /// happens before re-authentication succeeds.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) throw AuthException('Please log in again and retry.');
    final uid = user.uid;

    try {
      await user.reauthenticateWithCredential(fb.EmailAuthProvider.credential(email: email, password: password)).timeout(_timeout);
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential' || e.code == 'user-mismatch') {
        throw AuthException('That password is incorrect.');
      }
      if (e.code == 'too-many-requests') {
        throw AuthException('Too many attempts. Please wait a few minutes and try again.');
      }
      throw AuthException(_friendlyError(e));
    } on TimeoutException {
      throw AuthException(_networkError);
    } catch (_) {
      throw AuthException(_genericError);
    }

    try {
      await CommunityService.deleteAllUserContent(uid).timeout(const Duration(seconds: 60));
      await _userDoc(uid).delete().timeout(_timeout);
    } on TimeoutException {
      throw AuthException("Couldn't reach the server. Check your connection and try again.");
    } catch (_) {
      throw AuthException("Couldn't delete your data. Check your connection and try again.");
    }

    try {
      await user.delete().timeout(_timeout);
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw AuthException('For security, please log out, log back in, and try deleting again.');
      }
      throw AuthException(_friendlyError(e));
    } on TimeoutException {
      throw AuthException(_networkError);
    } catch (_) {
      throw AuthException(_genericError);
    }

    _onboarding = null;
    _profileLoadFailed = false;
    await _wipeLocalData();
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
