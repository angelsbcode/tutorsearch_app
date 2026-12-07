import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  Future<void> signOut() => _auth.signOut();

  Future<String?> getCurrentRole() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final document = await _firestore.collection('user').doc(user.uid).get();
    final role = document.data()?['rol'];
    return role is String ? role : null;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  Future<UserCredential> createAccount({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase no devolvió el usuario recién creado.');
    }

    await user.updateDisplayName(name.trim());

    try {
      await _firestore.collection('user').doc(user.uid).set({
        'correo': user.email,
        'creadoEn': FieldValue.serverTimestamp(),
        'nombreCompleto': name.trim(),
        'rol': role.trim().toLowerCase(),
      });
    } catch (error, stackTrace) {
      try {
        await user.delete();
      } catch (rollbackError) {
        throw StateError(
          'No se pudo guardar el perfil en Firestore ($error) y tampoco '
          'revertir la cuenta de Firebase Authentication ($rollbackError).',
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    return credential;
  }

  static String messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'El correo no tiene un formato válido.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'El correo o la contraseña son incorrectos.';
        case 'email-already-in-use':
          return 'Ya existe una cuenta con ese correo.';
        case 'weak-password':
          return 'La contraseña no cumple los requisitos de Firebase.';
        case 'too-many-requests':
          return 'Hubo demasiados intentos. Espera un momento e inténtalo de nuevo.';
        case 'network-request-failed':
          return 'No hay conexión. Revisa tu internet e inténtalo de nuevo.';
        case 'operation-not-allowed':
          return 'Firebase aún no tiene habilitado el acceso con correo y contraseña.';
      }
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Firebase rechazó el acceso a Firestore. Revisa sus reglas.';
        case 'unavailable':
        case 'network-request-failed':
          return 'No hay conexión con Firebase. Revisa tu internet e inténtalo de nuevo.';
        default:
          return 'Firebase no pudo completar la operación (${error.code}).';
      }
    }

    return 'No se pudo completar la operación: $error';
  }
}
