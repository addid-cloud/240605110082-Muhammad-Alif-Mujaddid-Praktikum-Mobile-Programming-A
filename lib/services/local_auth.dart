import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'local_store.dart';

class LocalUser {
  const LocalUser({required this.name, required this.email});
  final String name;
  final String email;
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

/// Device-only demo accounts. This does not authenticate against a server.
class LocalAuth {
  LocalAuth({required this.store, this.iterations = 600000});

  final LocalStore store;
  final int iterations;
  static const _accountsKey = 'jelajah.accounts.v1';
  static const _sessionKey = 'jelajah.session.v1';

  Future<Map<String, dynamic>> _accounts() async {
    final value = await store.read(_accountsKey);
    return value == null ? {} : jsonDecode(value) as Map<String, dynamic>;
  }

  Future<LocalUser?> restoreSession() async {
    final email = await store.read(_sessionKey);
    if (email == null) return null;
    final account = (await _accounts())[email] as Map<String, dynamic>?;
    return account == null
        ? null
        : LocalUser(name: account['name'] as String, email: email);
  }

  Future<String> _hash(String password, List<int> salt, int rounds) async {
    final key = await Pbkdf2.hmacSha256(
      iterations: rounds,
      bits: 256,
    ).deriveKeyFromPassword(password: password, nonce: salt);
    return base64Encode(await key.extractBytes());
  }

  Future<LocalUser> register(String name, String email, String password) async {
    name = name.trim();
    email = email.trim().toLowerCase();
    if (name.length < 2 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw const AuthException('Masukkan nama dan email yang valid.');
    }
    if (password.length < 8) {
      throw const AuthException('Kata sandi minimal 8 karakter.');
    }
    final accounts = await _accounts();
    if (accounts.containsKey(email)) {
      throw const AuthException('Email sudah terdaftar. Silakan masuk.');
    }
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    accounts[email] = {
      'name': name,
      'salt': base64Encode(salt),
      'hash': await _hash(password, salt, iterations),
      'iterations': iterations,
    };
    await store.write(_accountsKey, jsonEncode(accounts));
    await store.write(_sessionKey, email);
    return LocalUser(name: name, email: email);
  }

  Future<LocalUser> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final account = (await _accounts())[email] as Map<String, dynamic>?;
    if (account == null) {
      throw const AuthException('Email atau kata sandi salah.');
    }
    final actual = base64Decode(
      await _hash(
        password,
        base64Decode(account['salt'] as String),
        account['iterations'] as int,
      ),
    );
    final expected = base64Decode(account['hash'] as String);
    var difference = actual.length ^ expected.length;
    for (var i = 0; i < actual.length && i < expected.length; i++) {
      difference |= actual[i] ^ expected[i];
    }
    if (difference != 0) {
      throw const AuthException('Email atau kata sandi salah.');
    }
    await store.write(_sessionKey, email);
    return LocalUser(name: account['name'] as String, email: email);
  }

  Future<void> logout() => store.remove(_sessionKey);
}
