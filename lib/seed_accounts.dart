// Script sekali jalan:
// flutter run -d chrome -t lib/seed_accounts.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'data/sample_spots.dart';
import 'firebase_options.dart';

const password = 'SpotHunt123!';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MaterialApp(home: SeedPage()));
}

class SeedPage extends StatefulWidget {
  const SeedPage({super.key});

  @override
  State<SeedPage> createState() => _SeedPageState();
}

class _SeedPageState extends State<SeedPage> {
  final _log = <String>[];
  bool _running = false;

  void _say(String text) => setState(() => _log.add(text));

  Future<void> _seed() async {
    setState(() => _running = true);
    final auth = FirebaseAuth.instance;
    final db = FirebaseFirestore.instance;
    var failed = 0;

    for (final entry in sampleUsers.entries) {
      final name = entry.value;
      final email =
          '${name.split(' ').first.toLowerCase()}@spothunt.example.com';
      try {
        UserCredential result;
        try {
          result = await auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } on FirebaseAuthException catch (e) {
          if (e.code != 'email-already-in-use') rethrow;
          result = await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        }
        final user = result.user!;
        await user.updateDisplayName(name);
        await db.collection('users').doc(user.uid).set({
          'email': email,
          'displayName': name,
          'photoUrl': null,
          'createdAt': Timestamp.now(),
        }, SetOptions(merge: true));
        _say('Akun siap: $email');

        final spots = sampleSpots.where((s) => s.userId == entry.key);
        for (final spot in spots) {
          await db.collection('spots').doc(spot.id).set({
            ...spot.toMap(),
            'userId': user.uid,
          });
        }
        _say('  ${spots.length} spot tersimpan');
      } catch (e) {
        failed++;
        _say('GAGAL $email: $e');
      }
    }
    await auth.signOut();
    _say(failed == 0 ? 'SELESAI.' : 'Selesai, $failed akun gagal.');
    setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat akun contoh')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ElevatedButton(
          onPressed: _running ? null : _seed,
          child: Text(_running ? 'Memproses...' : 'Buat 5 akun dan spot'),
        ),
        const SizedBox(height: 16),
        for (final line in _log) SelectableText(line),
      ],
    ),
  );
}
