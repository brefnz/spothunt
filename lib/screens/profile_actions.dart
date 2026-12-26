import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/spot_provider.dart';
import '../services/storage_service.dart';
import '../widgets/spot_ui.dart';
import '../widgets/top_bar.dart';
import 'add_spot_page.dart';

void _say(ScaffoldMessengerState messenger, String text) =>
    messenger.showSnackBar(SnackBar(content: Text(text)));

Future<void> showInfo(BuildContext context, String title, Widget body) =>
    showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title, style: ts(18, FontWeight.w800)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(child: body),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );

/// Daftar spot milik user, semua status.
class MySpotsPage extends StatefulWidget {
  const MySpotsPage({super.key});

  @override
  State<MySpotsPage> createState() => _MySpotsPageState();
}

class _MySpotsPageState extends State<MySpotsPage>
    with SearchAware<MySpotsPage> {
  String _status = 'all';

  @override
  Widget build(BuildContext context) {
    final all = context.watch<SpotProvider>().userSpots;
    final q = searchController.text.toLowerCase().trim();
    final spots = all
        .where((s) => _status == 'all' || s.status == _status)
        .where((s) => '${s.title} ${s.address}'.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      backgroundColor: pageBg,
      appBar: const TopBar(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: mint,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddSpotPage()),
        ),
        icon: const Icon(Icons.add, color: navy),
        label: Text('Add Spot', style: ts(14, FontWeight.w800)),
      ),
      body: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SearchField(),
            const SizedBox(height: 14),
            Text('My Spots', style: ts(24, FontWeight.w800)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in ['all', 'published', 'pending', 'rejected'])
                  ChoiceChip(
                    label: Text(
                      '$v (${all.where((s) => v == 'all' || s.status == v).length})',
                    ),
                    selected: _status == v,
                    selectedColor: mint,
                    onSelected: (_) => setState(() => _status = v),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: spots.isEmpty
                  ? const Center(child: Text('Belum ada spot di sini.'))
                  : GridView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      gridDelegate: spotGrid(false),
                      itemCount: spots.length,
                      itemBuilder: (_, i) => SpotTile(spot: spots[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showNotifications(BuildContext context) async {
  final spots = context.read<SpotProvider>().userSpots;
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  final on = prefs.getBool('notifications') ?? true;
  const text = {
    'pending': 'sedang ditinjau',
    'published': 'sudah dipublikasikan',
    'rejected': 'ditolak',
  };
  await showInfo(
    context,
    'Notifikasi',
    !on || spots.isEmpty
        ? Text(on ? 'Belum ada notifikasi.' : 'Notifikasi dimatikan.')
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in spots)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${s.title} ${text[s.status] ?? s.status}.'),
                ),
            ],
          ),
  );
}

/// Sakelar yang disimpan di perangkat.
Future<void> showSwitch(
  BuildContext context,
  String title,
  String label,
  String key,
  bool fallback,
) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  var value = prefs.getBool(key) ?? fallback;
  await showInfo(
    context,
    title,
    StatefulBuilder(
      builder: (context, set) => SwitchListTile(
        title: Text(label),
        value: value,
        onChanged: (v) {
          set(() => value = v);
          prefs.setBool(key, v);
        },
      ),
    ),
  );
}

Future<void> showPrivacy(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  final email = FirebaseAuth.instance.currentUser?.email;
  return showInfo(
    context,
    'Privacy Settings',
    Column(
      children: [
        Text('Akun: ${email ?? '-'}'),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: email == null
              ? null
              : () async {
                  try {
                    await FirebaseAuth.instance.sendPasswordResetEmail(
                      email: email,
                    );
                    _say(messenger, 'Link ganti password dikirim ke $email');
                  } catch (e) {
                    _say(messenger, 'Gagal mengirim email: $e');
                  }
                },
          child: const Text('Kirim link ganti password'),
        ),
      ],
    ),
  );
}

Future<void> showSettings(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const SettingsPage()),
);

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  Widget _group(String title, List<Widget> items) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(title, style: ts(16, FontWeight.w800)),
          ),
          ...items,
        ],
      ),
    ),
  );

  Widget _toggle(IconData icon, String label, String key, bool fallback) =>
      SwitchListTile(
        secondary: Icon(icon, color: navy),
        title: Text(label, style: ts(14)),
        value: _prefs?.getBool(key) ?? fallback,
        onChanged: (v) async {
          await _prefs?.setBool(key, v);
          if (mounted) setState(() {});
        },
      );

  Widget _link(IconData icon, String label, VoidCallback onTap) => ListTile(
    leading: Icon(icon, color: navy),
    title: Text(label, style: ts(14)),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: const TopBar(),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: pageWidth),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Settings', style: ts(24, FontWeight.w800)),
            const SizedBox(height: 14),
            _group('Notifikasi', [
              _toggle(
                Icons.notifications_none,
                'Notifikasi status spot',
                'notifications',
                true,
              ),
            ]),
            _group('Tampilan peta', [
              _toggle(
                Icons.satellite_alt,
                'Mode Satellite saat app dibuka',
                'satellite',
                false,
              ),
            ]),
            _group('Akun & bantuan', [
              _link(
                Icons.shield_outlined,
                'Privacy',
                () => showPrivacy(context),
              ),
              _link(
                Icons.help_outline,
                'Help & Support',
                () => showHelp(context),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}

Future<void> showNotificationSettings(BuildContext context) => showSwitch(
  context,
  'Notification Settings',
  'Tampilkan notifikasi status spot',
  'notifications',
  true,
);

Future<void> showAppPreferences(BuildContext context) => showSwitch(
  context,
  'App Preferences',
  'Buka peta dalam mode Satellite',
  'satellite',
  false,
);

Future<void> showHelp(BuildContext context) => showInfo(
  context,
  'Help & Support',
  const Text(
    'Tambah spot: tekan tombol + lalu isi form. Spot tampil setelah disetujui.\n\n'
    'Simpan spot: tekan ikon hati.\n\n'
    'Lokasi tidak muncul: aktifkan GPS dan izin lokasi.',
  ),
);

Future<void> editName(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  var name = user.displayName ?? '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('My Profile'),
      content: TextFormField(
        initialValue: name,
        onChanged: (v) => name = v,
        decoration: const InputDecoration(labelText: 'Nama'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
  if (ok != true || name.trim().isEmpty) return;
  try {
    await user.updateDisplayName(name.trim());
    await user.reload();
  } catch (e) {
    _say(messenger, 'Gagal menyimpan nama: $e');
  }
}

Future<void> changePhoto(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 800,
    );
    if (image == null) return;
    final url = await StorageService().uploadImage(
      imageFile: image,
      spotId: 'profile_${user.uid}',
    );
    await user.updatePhotoURL(url);
    await user.reload();
  } catch (e) {
    _say(messenger, 'Gagal mengganti foto: $e');
  }
}
