import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get userChanges => _auth.userChanges();

  Future<void> signOut() => _auth.signOut();

  Future<String?> getCurrentRole() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final token = await user.getIdTokenResult();
    if (token.claims?['admin'] == true) return 'admin';

    final document = await _firestore.collection('user').doc(user.uid).get();
    final role = document.data()?['rol'];
    return role is String ? role : null;
  }

  Future<void> updateProfile({required String name, XFile? image}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Debes iniciar sesión para editar tu perfil.');
    }

    final cleanName = name.trim();
    if (cleanName.length < 2 || cleanName.length > 100) {
      throw ArgumentError('El nombre debe tener entre 2 y 100 caracteres.');
    }

    Uint8List? imageBytes;
    String? contentType;
    String? safeName;
    if (image != null) {
      imageBytes = await image.readAsBytes();
      if (imageBytes.length > 5 * 1024 * 1024) {
        throw ArgumentError('La imagen debe pesar menos de 5 MB.');
      }

      contentType =
          image.mimeType ??
          (image.name.toLowerCase().endsWith('.png')
              ? 'image/png'
              : image.name.toLowerCase().endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg');
      if (!contentType.startsWith('image/')) {
        throw ArgumentError('Selecciona un archivo de imagen válido.');
      }
      safeName = image.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    }

    final profileRef = _firestore.collection('user').doc(user.uid);
    final previousProfile = await profileRef.get();
    if (!previousProfile.exists) {
      throw StateError('No se encontró el perfil del usuario en Firestore.');
    }
    final previousData = previousProfile.data();
    final previousName = user.displayName;
    final previousPhotoUrl = user.photoURL;
    Reference? uploadedImage;
    var imageUploaded = false;
    String? newPhotoUrl;

    try {
      if (imageBytes != null && contentType != null && safeName != null) {
        uploadedImage = _storage.ref(
          'profile_photos/${user.uid}/'
          '${DateTime.now().millisecondsSinceEpoch}_$safeName',
        );
        await uploadedImage.putData(
          imageBytes,
          SettableMetadata(contentType: contentType),
        );
        imageUploaded = true;
        newPhotoUrl = await uploadedImage.getDownloadURL();
      }

      await profileRef.set({
        'nombreCompleto': cleanName,
        'fotoUrl': ?newPhotoUrl,
      }, SetOptions(merge: true));
      await user.updateDisplayName(cleanName);
      if (newPhotoUrl != null) {
        await user.updatePhotoURL(newPhotoUrl);
      }
    } catch (error, stackTrace) {
      try {
        await user.updateDisplayName(previousName);
        await user.updatePhotoURL(previousPhotoUrl);
        if (previousData == null) {
          await profileRef.delete();
        } else {
          await profileRef.set(previousData);
        }
        if (imageUploaded && uploadedImage != null) {
          try {
            await uploadedImage.delete();
          } on FirebaseException catch (cleanupError) {
            if (cleanupError.code != 'object-not-found') rethrow;
          }
        }
      } catch (rollbackError) {
        throw StateError(
          'No se pudo actualizar el perfil ($error) y la restauración '
          'también falló ($rollbackError).',
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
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
        'estado': 'activo',
        'fotoUrl': null,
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
    if (error is FirebaseFunctionsException) {
      return error.message?.trim().isNotEmpty == true
          ? error.message!.trim()
          : 'La operación en Firebase Functions falló (${error.code}).';
    }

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
          return 'Firebase rechazó el acceso. Revisa las reglas de Firestore y Storage.';
        case 'object-not-found':
        case 'bucket-not-found':
          return 'Firebase Storage no encontró la foto. Comprueba que Storage '
              'tenga un bucket creado y que sus reglas estén desplegadas.';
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
