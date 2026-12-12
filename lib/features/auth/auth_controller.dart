import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/firebase_options.dart';
import '../profile/profile_media.dart';

enum AccountType { lawyer, student }

/// Private account record, stored at /users/{uid}. Owner-only by rules.
class PrivateAccount {
  const PrivateAccount({required this.displayName, required this.accountType, this.phone = ''});
  final String displayName;
  final AccountType accountType;
  final String phone;
}

/// Public profile, stored at /publicProfiles/{uid}. Visible to any signed-in
/// user. Contains no email, phone or anything private. Nothing in it decides
/// verification: it is only what the person chose to show.
class PublicProfile {
  const PublicProfile({
    required this.uid,
    required this.displayName,
    required this.accountType,
    this.headline = '',
    this.governorate = '',
    this.specialization = '',
    this.bio = '',
  });
  final String uid, displayName, headline, governorate, specialization, bio;
  final AccountType accountType;

  static PublicProfile? fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    if (m == null) return null;
    return PublicProfile(
      uid: d.id,
      displayName: (m['displayName'] ?? '').toString(),
      accountType: m['accountType'] == 'student' ? AccountType.student : AccountType.lawyer,
      headline: (m['headline'] ?? '').toString(),
      governorate: (m['governorate'] ?? '').toString(),
      specialization: (m['specialization'] ?? '').toString(),
      bio: (m['bio'] ?? '').toString(),
    );
  }
}

class AuthFailure implements Exception {
  AuthFailure(this.ar, this.en);
  final String ar, en;
  String of(bool isAr) => isAr ? ar : en;
}

AuthFailure _map(Object e) {
  if (e is AuthFailure) return e;
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return AuthFailure('البريد الإلكتروني غير صالح.', 'That email address is not valid.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthFailure('البريد أو كلمة المرور غير صحيحة.', 'Email or password is incorrect.');
      case 'email-already-in-use':
        return AuthFailure('هذا البريد مسجل بالفعل. سجّل الدخول بدلاً من ذلك.',
            'That email is already registered. Sign in instead.');
      case 'weak-password':
        return AuthFailure('كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل.', 'Password is too weak. Use at least 8 characters.');
      case 'network-request-failed':
        return AuthFailure('تعذر الاتصال بالشبكة. تحقق من الإنترنت وحاول مرة أخرى.',
            'Could not reach the network. Check your connection and try again.');
      case 'too-many-requests':
        return AuthFailure('محاولات كثيرة. انتظر قليلاً ثم حاول مرة أخرى.', 'Too many attempts. Wait a little and try again.');
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return AuthFailure('أُغلقت نافذة جوجل قبل إتمام الدخول.', 'The Google window was closed before sign-in finished.');
      case 'popup-blocked':
        return AuthFailure('المتصفح منع نافذة جوجل. اسمح بالنوافذ المنبثقة ثم أعد المحاولة.',
            'The browser blocked the Google window. Allow pop-ups and try again.');
      case 'requires-recent-login':
        return AuthFailure('لأمان حسابك، سجّل الخروج ثم ادخل مجدداً قبل هذه العملية.',
            'For your security, sign out and sign in again before doing this.');
      default:
        return AuthFailure('تعذر إتمام العملية (${e.code}).', 'The request could not be completed (${e.code}).');
    }
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') {
      return AuthFailure('الخادم رفض العملية. لم يُحفظ شيء.', 'The server refused this. Nothing was saved.');
    }
    if (e.code == 'unavailable') {
      return AuthFailure('الخدمة غير متاحة الآن أو لا يوجد اتصال. لم يُحفظ شيء.',
          'The service is unavailable or you are offline. Nothing was saved.');
    }
    return AuthFailure('تعذر الحفظ (${e.code}). لم يُحفظ شيء.', 'Could not save (${e.code}). Nothing was saved.');
  }
  return AuthFailure('حدث خطأ غير متوقع. لم تكتمل العملية.', 'Something unexpected went wrong. It did not complete.');
}

enum BackendState { starting, ready, failed }

/// Owns Firebase initialisation, the signed-in user and the account records.
class AuthController extends ChangeNotifier {
  BackendState state = BackendState.starting;
  User? user;
  PrivateAccount? account; // null until loaded or when the record is missing
  bool accountLoaded = false;
  PublicProfile? published; // the user's own public profile, if published
  ProfileMedia? media; // the user's own photo and cover, if any

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: firebaseWebOptions).timeout(const Duration(seconds: 20));
      _auth.authStateChanges().listen(_onUser, onError: (_) {});
      state = BackendState.ready;
    } catch (_) {
      state = BackendState.failed;
    }
    notifyListeners();
  }

  Future<void> _onUser(User? u) async {
    user = u;
    account = null;
    published = null;
    media = null;
    accountLoaded = false;
    notifyListeners();
    if (u != null) await reloadRecords();
  }

  Future<void> reloadRecords() async {
    final u = user;
    if (u == null) return;
    try {
      final a = await _db.collection('users').doc(u.uid).get();
      final m = a.data();
      account = m == null
          ? null
          : PrivateAccount(
              displayName: (m['displayName'] ?? '').toString(),
              accountType: m['accountType'] == 'student' ? AccountType.student : AccountType.lawyer,
              phone: (m['phone'] ?? '').toString(),
            );
      final p = await _db.collection('publicProfiles').doc(u.uid).get();
      published = PublicProfile.fromDoc(p);
      try {
        final m = await _db.collection('profileMedia').doc(u.uid).get();
        media = ProfileMedia.fromDoc(m);
      } catch (_) {
        media = null; // a missing or refused media record never blocks the account
      }
      accountLoaded = true;
    } catch (_) {
      accountLoaded = false;
    }
    notifyListeners();
  }

  Future<T> _run<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      throw _map(e);
    }
  }

  Future<void> signIn(String email, String password) =>
      _run(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signInWithGoogle() => _run(() => _auth.signInWithPopup(GoogleAuthProvider()));

  /// Creates the sign-in account, then the private record. If the private
  /// record cannot be saved, the failure is reported and the account page
  /// offers to finish it. It never pretends everything worked.
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required AccountType type,
  }) async {
    await _run(() async {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await cred.user?.updateDisplayName(name.trim());
    });
    await saveAccount(name: name, type: type);
    try {
      await _auth.currentUser?.sendEmailVerification();
    } catch (_) {}
  }

  Future<void> saveAccount({required String name, required AccountType type, String phone = ''}) async {
    final u = _auth.currentUser;
    if (u == null) throw AuthFailure('سجّل الدخول أولاً.', 'Sign in first.');
    await _run(() => _db.collection('users').doc(u.uid).set({
          'displayName': name.trim(),
          'accountType': type.name,
          'phone': phone.trim(),
          'email': u.email ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)));
    await reloadRecords();
  }

  Future<void> publish({
    required String headline,
    required String governorate,
    required String specialization,
    required String bio,
  }) async {
    final u = _auth.currentUser;
    final a = account;
    if (u == null || a == null) throw AuthFailure('أكمل بيانات الحساب أولاً.', 'Finish your account details first.');
    await _run(() => _db.collection('publicProfiles').doc(u.uid).set({
          'displayName': a.displayName,
          'accountType': a.accountType.name,
          'headline': headline.trim(),
          'governorate': governorate.trim(),
          'specialization': specialization.trim(),
          'bio': bio.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }));
    await reloadRecords();
  }

  /// Saves the profile photo. The bytes are already a compressed base64 JPEG
  /// made in the browser; nothing here re-encodes them.
  Future<void> savePhoto(String base64) => _saveMedia({'photo': base64});

  /// Saves the cover image, same shape as [savePhoto].
  Future<void> saveCover(String base64) => _saveMedia({'cover': base64});

  Future<void> removePhoto() => _saveMedia({'photo': FieldValue.delete()});

  Future<void> removeCover() => _saveMedia({'cover': FieldValue.delete()});

  Future<void> _saveMedia(Map<String, Object?> data) async {
    final u = _auth.currentUser;
    if (u == null) throw AuthFailure('سجّل الدخول أولاً.', 'Sign in first.');
    await _run(() => _db.collection('profileMedia').doc(u.uid).set({
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)));
    await reloadRecords();
  }

  Future<void> unpublish() async {
    final u = _auth.currentUser;
    if (u == null) return;
    await _run(() => _db.collection('publicProfiles').doc(u.uid).delete());
    await reloadRecords();
  }

  Future<List<PublicProfile>> listPublic() => _run(() async {
        final q = await _db.collection('publicProfiles').limit(100).get();
        return q.docs.map(PublicProfile.fromDoc).whereType<PublicProfile>().toList();
      });

  Future<void> resetPassword(String email) => _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> resendVerification() => _run(() async => _auth.currentUser?.sendEmailVerification());

  Future<void> signOut() => _run(() => _auth.signOut());

  /// Removes the public profile, the private record, then the sign-in account.
  Future<void> deleteAccountAndData() async {
    final u = _auth.currentUser;
    if (u == null) return;
    await _run(() async {
      // Prove the login is recent first, so we never delete data and then fail.
      final last = u.metadata.lastSignInTime;
      if (last == null || DateTime.now().difference(last).inMinutes > 4) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
      await _db.collection('publicProfiles').doc(u.uid).delete();
      try {
        await _db.collection('profileMedia').doc(u.uid).delete();
      } catch (_) {
        // the images must not block deleting the account itself
      }
      await _db.collection('users').doc(u.uid).delete();
      await u.delete();
    });
  }
}

class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({super.key, required AuthController controller, required super.child})
      : super(notifier: controller);
  static AuthController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()!.notifier!;
}

extension AuthX on BuildContext {
  AuthController get auth => AuthScope.of(this);
}
