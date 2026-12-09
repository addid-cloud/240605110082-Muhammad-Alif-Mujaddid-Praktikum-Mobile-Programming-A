import 'package:flutter/material.dart';

import '../services/local_auth.dart';

class AccountTab extends StatelessWidget {
  const AccountTab({
    super.key,
    required this.user,
    required this.savedCount,
    required this.onLogout,
  });
  final LocalUser? user;
  final int savedCount;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Ruang perjalananmu',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text('Semua cerita berawal dari rasa ingin tahu.'),
                const SizedBox(height: 28),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: const Color(0xFFD9EDAA),
                          child: Text(
                            user == null
                                ? 'T'
                                : user!.name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 30,
                              color: Color(0xFF123D32),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          user?.name ?? 'Penjelajah tamu',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user?.email ??
                              'Masuk untuk memiliki koleksi akun sendiri.',
                          textAlign: TextAlign.center,
                        ),
                        const Divider(height: 40),
                        Text(
                          '$savedCount destinasi disimpan',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.phone_android_rounded),
                  title: Text('Akun lokal untuk demo'),
                  subtitle: Text(
                    'Akun dan koleksi tersimpan di perangkat ini. Belum ada sinkronisasi antarperangkat.',
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  icon: Icon(
                    user == null ? Icons.login_rounded : Icons.logout_rounded,
                  ),
                  label: Text(
                    user == null ? 'Masuk atau daftar' : 'Keluar akun',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
