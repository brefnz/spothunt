import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';

import '../screens/profile_actions.dart';
import 'spot_ui.dart';

/// Dipakai bersama oleh semua halaman.
final searchController = TextEditingController();
final searchSubmitted = ValueNotifier<int>(0);
final openProfile = ValueNotifier<int>(0);

/// Halaman yang ikut disaring oleh kolom pencarian.
mixin SearchAware<T extends StatefulWidget> on State<T> {
  void _onSearch() => setState(() {});

  @override
  void initState() {
    super.initState();
    searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    searchController.removeListener(_onSearch);
    super.dispose();
  }
}

class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return Material(
      color: pageBg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 76,
          child: PageFrame(
            child: Row(
              children: [
                if (Navigator.canPop(context)) const BackButton(color: navy),
                Image.asset('assets/images/profile/logo.png', width: 48),
                const SizedBox(width: 8),
                if (wide) ...[
                  Text('SpotHunt\nCamera', style: ts(15, FontWeight.w800)),
                  const SizedBox(width: 28),
                ],
                const Spacer(),
                IconButton(
                  tooltip: 'Notifikasi',
                  onPressed: () => showNotifications(context),
                  icon: const Icon(Icons.notifications_none, color: navy),
                ),
                StreamBuilder<User?>(
                  stream: FirebaseAuth.instance.userChanges(),
                  builder: (context, _) {
                    final photo = FirebaseAuth.instance.currentUser?.photoURL;
                    return IconButton(
                      tooltip: 'Profile',
                      onPressed: () {
                        Navigator.popUntil(context, (route) => route.isFirst);
                        openProfile.value++;
                      },
                      icon: CircleAvatar(
                        backgroundColor: mint,
                        backgroundImage: photo == null
                            ? null
                            : NetworkImage(photo),
                        child: photo == null
                            ? const Icon(Icons.person, color: navy)
                            : null,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key});

  @override
  Widget build(BuildContext context) => TextField(
    controller: searchController,
    style: ts(14),
    onSubmitted: (_) => searchSubmitted.value++,
    decoration: const InputDecoration(
      hintText: 'Search location...',
      prefixIcon: Icon(Icons.search, color: navy),
    ),
  );
}
