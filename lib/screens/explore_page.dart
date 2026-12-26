import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../widgets/top_bar.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/spot_ui.dart';

const _distances = <String, (double, double)>{
  'Any': (0, double.infinity),
  'Within 1 km': (0, 1),
  '1 – 5 km': (1, 5),
  '5 – 10 km': (5, 10),
  'Above 10 km': (10, double.infinity),
};

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage>
    with SearchAware<ExplorePage> {
  String _category = 'All', _distance = 'Any';
  bool _list = false;
  Position? _position;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SpotProvider>().listenPublishedSpots();
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<WishlistProvider>().listenWishlist(user.uid);
      }
    });
  }

  bool _matches(SpotModel s) {
    final q = searchController.text.toLowerCase().trim();
    if (q.isNotEmpty &&
        !'${s.title} ${s.category} ${s.address}'.toLowerCase().contains(q)) {
      return false;
    }
    if (_category != 'All' && s.category.trim() != _category) return false;
    final p = _position;
    if (_distance == 'Any' || p == null) return true;
    final km =
        Geolocator.distanceBetween(
          p.latitude,
          p.longitude,
          s.latitude,
          s.longitude,
        ) /
        1000;
    final (min, max) = _distances[_distance]!;
    return km >= min && km <= max;
  }

  Future<void> _apply(String category, String distance) async {
    if (distance != 'Any' && _position == null) {
      try {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        _position = await Geolocator.getCurrentPosition();
      } catch (_) {
        distance = 'Any';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lokasi tidak bisa diambil.')),
          );
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _category = category;
      _distance = distance;
    });
  }

  void _openFilter(List<String> categories) {
    var category = _category;
    var distance = _distance;

    showDialog(
      context: context,
      barrierColor: Colors.black12,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) {
          Widget chips(
            Iterable<String> items,
            String selected,
            ValueChanged<String> onPick,
          ) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in items)
                ChoiceChip(
                  label: Text(item, style: ts(13)),
                  selected: item == selected,
                  selectedColor: mint,
                  showCheckmark: false,
                  onSelected: (_) => setLocal(() => onPick(item)),
                ),
            ],
          );

          return Dialog(
            alignment: Alignment.topRight,
            backgroundColor: Colors.white,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Filter Spots', style: ts(20, FontWeight.w800)),
                    const SizedBox(height: 16),
                    Text('Category', style: ts(14, FontWeight.w800)),
                    const SizedBox(height: 8),
                    chips(categories, category, (v) => category = v),
                    const SizedBox(height: 16),
                    Text('Distance', style: ts(14, FontWeight.w800)),
                    const SizedBox(height: 8),
                    chips(_distances.keys, distance, (v) => distance = v),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setLocal(() {
                              category = 'All';
                              distance = 'Any';
                            }),
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              _apply(category, distance);
                            },
                            child: const Text('Apply Filter'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SpotProvider>();
    final spots = provider.publishedSpots.where(_matches).toList();
    final categories = <String>{
      'All',
      for (final s in provider.publishedSpots)
        if (s.category.trim().isNotEmpty) s.category.trim(),
    }.toList();

    return SpotScaffold(
      icon: Icons.explore_outlined,
      title: 'Explore Spots',
      subtitle: '${spots.length} photography spots',
      actions: [
        IconButton(
          tooltip: 'Filter',
          style: IconButton.styleFrom(backgroundColor: mint),
          onPressed: () => _openFilter(categories),
          icon: const Icon(Icons.filter_alt_outlined, color: navy),
        ),
        viewToggle(_list, (v) => setState(() => _list = v)),
      ],
      child: provider.isLoading && spots.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : spots.isEmpty
          ? Center(
              child: Text(
                provider.errorMessage ?? 'Belum ada spot yang cocok.',
                style: ts(14),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              gridDelegate: spotGrid(_list),
              itemCount: spots.length,
              itemBuilder: (_, i) => SpotTile(spot: spots[i]),
            ),
    );
  }
}
