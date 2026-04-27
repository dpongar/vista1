import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:proyecto_final_2dam/firebase_options.dart';

class UserCreationResult {
  const UserCreationResult({
    this.uid,
    this.errorMessage,
  });

  final String? uid;
  final String? errorMessage;
}

Future<UserCreationResult> registerUserForAdminPanel({
  required String email,
  required String password,
}) async {
  final FirebaseApp secondaryApp = await Firebase.initializeApp(
    name: 'vista1-admin-${DateTime.now().microsecondsSinceEpoch}',
    options: DefaultFirebaseOptions.currentPlatform,
  );

  try {
    final credential = await FirebaseAuth.instanceFor(
      app: secondaryApp,
    ).createUserWithEmailAndPassword(email: email, password: password);

    return UserCreationResult(uid: credential.user?.uid);
  } on FirebaseAuthException catch (e) {
    return UserCreationResult(errorMessage: _mapFirebaseError(e.code));
  } catch (_) {
    return const UserCreationResult(
      errorMessage: 'No se pudo registrar el usuario.',
    );
  } finally {
    await secondaryApp.delete();
  }
}

String _mapFirebaseError(String code) {
  switch (code) {
    case 'email-already-in-use':
      return 'Ese email ya está registrado.';
    case 'invalid-email':
      return 'El formato del email no es válido.';
    case 'weak-password':
      return 'La contraseña es demasiado débil.';
    default:
      return 'No se pudo registrar el usuario.';
  }
}
