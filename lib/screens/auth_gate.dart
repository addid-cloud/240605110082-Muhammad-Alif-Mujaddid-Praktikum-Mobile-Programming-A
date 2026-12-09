import 'package:flutter/material.dart';

import '../services/local_auth.dart';
import '../services/local_store.dart';
import 'auth_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.auth, required this.builder});
  final LocalAuth? auth;
  final Widget Function(LocalUser?, LocalStore, Future<void> Function())
  builder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final LocalAuth _auth =
      widget.auth ?? LocalAuth(store: PreferencesStore());
  LocalUser? _user;
  bool _loading = true;
  bool _guest = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final user = await _auth.restoreSession();
      if (mounted) {
        setState(() {
          _user = user;
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Penyimpanan akun tidak dapat dibuka. Silakan coba lagi.';
        });
      }
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.logout();
      if (mounted) {
        setState(() {
          _user = null;
          _guest = false;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum dapat keluar akun. Coba lagi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!),
                TextButton(onPressed: _restore, child: const Text('Coba lagi')),
              ],
            ),
          ),
        ),
      );
    }
    if (_user != null || _guest) {
      return widget.builder(_user, _auth.store, _logout);
    }
    return AuthPage(
      auth: _auth,
      onAuthenticated: (user) => setState(() => _user = user),
      onGuest: () => setState(() => _guest = true),
    );
  }
}
