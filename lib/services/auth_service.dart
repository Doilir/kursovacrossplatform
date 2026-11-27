import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const int kDefaultDailyGoal = 2000;

/// Робота з Firebase Authentication та профілем користувача.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  /// Реєстрація нового користувача + створення документа профілю.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    await _userDoc(user.uid).set({
      'name': name.trim(),
      'email': email.trim(),
      'dailyGoal': kDefaultDailyGoal,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();

  /// Потік профілю (ім'я, денна норма).
  Stream<Map<String, dynamic>> profileStream() {
    final uid = _auth.currentUser!.uid;
    return _userDoc(uid).snapshots().map((s) => s.data() ?? {});
  }

  Future<void> setDailyGoal(int goal) async {
    final uid = _auth.currentUser!.uid;
    await _userDoc(uid).set({'dailyGoal': goal}, SetOptions(merge: true));
  }

  /// Видалення облікового запису: повторна автентифікація, видалення всіх
  /// записів їжі, документа профілю та самого користувача.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: password,
    );
    await user.reauthenticateWithCredential(cred);

    final meals = _userDoc(user.uid).collection('meals');
    while (true) {
      final snap = await meals.limit(400).get();
      if (snap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await _userDoc(user.uid).delete();
    await user.delete();
  }
}

/// Переклад кодів помилок Firebase Auth українською.
String authErrorMessage(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'Некоректна адреса електронної пошти.';
      case 'user-disabled':
        return 'Цей обліковий запис заблоковано.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Невірна пошта або пароль.';
      case 'email-already-in-use':
        return 'Користувач з такою поштою вже існує.';
      case 'weak-password':
        return 'Занадто простий пароль (мінімум 6 символів).';
      case 'network-request-failed':
        return 'Немає з\u2019єднання з інтернетом.';
      case 'too-many-requests':
        return 'Забагато спроб. Спробуйте пізніше.';
      case 'requires-recent-login':
        return 'Потрібно увійти заново.';
      case 'operation-not-allowed':
        return 'У Firebase не увімкнено вхід через Email/Password.';
    }
    return 'Помилка автентифікації: ${e.code}';
  }
  if (e is FirebaseException) {
    return 'Помилка Firebase: ${e.message ?? e.code}';
  }
  return 'Сталася помилка: $e';
}
