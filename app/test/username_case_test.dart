import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:clippo/core/data/auth_repository.dart';
import 'package:clippo/core/data/friends_repository.dart';

/// Anota o documento pedido e responde como quem está sem internet.
class _FakeFirestore extends Fake implements FirebaseFirestore {
  final paths = <String>[];

  @override
  DocumentReference<Map<String, dynamic>> doc(String documentPath) {
    paths.add(documentPath);
    throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
  }
}

class _FakeFunctions extends Fake implements FirebaseFunctions {
  final sent = <String, Object?>{};

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) =>
      _FakeCallable((payload) => sent[name] = payload);
}

class _FakeCallable extends Fake implements HttpsCallable {
  _FakeCallable(this._onCall);

  final void Function(Object?) _onCall;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    _onCall(parameters);
    return _FakeResult<T>();
  }
}

class _FakeResult<T> extends Fake implements HttpsCallableResult<T> {}

class _FakeAuth extends Fake implements FirebaseAuth {}

class _FakeGoogle extends Fake implements GoogleSignIn {}

/// "Rafa" e "rafa" são o mesmo nome: o app guarda como a pessoa escreveu, mas a trava
/// `usernames/{@}` é sempre em minúsculas.
void main() {
  late _FakeFirestore firestore;
  late _FakeFunctions functions;
  late AuthRepository auth;

  setUp(() {
    firestore = _FakeFirestore();
    functions = _FakeFunctions();
    auth = AuthRepository(
      auth: _FakeAuth(),
      firestore: firestore,
      functions: functions,
      google: _FakeGoogle(),
    );
  });

  test('conferir se o @ está livre procura a trava em minúsculas', () async {
    await auth.isUsernameTaken('@Rafa.Costa');
    expect(firestore.paths, ['usernames/rafa.costa']);
  });

  test('procurar um amigo pelo @ não depende das maiúsculas', () async {
    final friends = FriendsRepository(firestore: firestore);
    await expectLater(friends.findByUsername('@Rafa.Costa'), throwsA(isA<FriendsFailure>()));
    expect(firestore.paths, ['usernames/rafa.costa']);
  });

  test('criar e editar o perfil mandam o @ como a pessoa escreveu', () async {
    await auth.completeProfile(name: 'Rafa', username: ' @RafaCosta ', birthDate: '2000-01-01');
    await auth.updateProfile(username: 'RafaC');
    expect(functions.sent['completeProfile'], containsPair('username', 'RafaCosta'));
    expect(functions.sent['updateProfile'], {'username': 'RafaC'});
  });
}
