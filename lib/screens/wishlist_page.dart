import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/top_bar.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/spot_ui.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage>
    with SearchAware<WishlistPage> {
  bool _list = false;
  final _spots = <String, Future<SpotModel?>>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<WishlistProvider>().listenWishlist(user.uid);
      }
    });
  }

  Widget _item(String id) => FutureBuilder<SpotModel?>(
    future: _spots.putIfAbsent(id, () {
      // Ditunda agar provider tidak notify saat build berlangsung.
      final provider = context.read<SpotProvider>();
      return Future.microtask(() => provider.getSpotById(id));
    }),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      final spot = snapshot.data;
      if (spot == null) {
        return Center(
          child: TextButton.icon(
            onPressed: () {
              final user = context.read<AuthProvider>().user;
              if (user == null) return;
              context.read<WishlistProvider>().removeWishlist(
                userId: user.uid,
                spotId: id,
              );
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Spot tidak tersedia, hapus'),
          ),
        );
      }
      final text = '${spot.title} ${spot.address}'.toLowerCase();
      return Opacity(
        // Hasil yang tidak cocok dengan pencarian diredupkan.
        opacity: text.contains(searchController.text.toLowerCase().trim())
            ? 1
            : 0.25,
        child: SpotTile(spot: spot),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistProvider>();
    final items = wishlist.wishlists;

    return SpotScaffold(
      icon: Icons.favorite_border,
      title: 'My Wishlist',
      subtitle: '${items.length} saved photography spots',
      actions: [viewToggle(_list, (v) => setState(() => _list = v))],
      child: items.isEmpty
          ? Center(
              child: wishlist.isLoading
                  ? const CircularProgressIndicator()
                  : Text(
                      wishlist.errorMessage ??
                          'Belum ada spot tersimpan. Tambahkan dari Explore.',
                      style: ts(14),
                    ),
            )
          : GridView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              gridDelegate: spotGrid(_list),
              itemCount: items.length,
              itemBuilder: (_, i) => KeyedSubtree(
                key: ValueKey(items[i].spotId),
                child: _item(items[i].spotId),
              ),
            ),
    );
  }
}
