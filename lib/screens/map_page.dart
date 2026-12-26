import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/top_bar.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/spot_ui.dart';
import 'add_spot_page.dart';
import 'explore_page.dart';
import 'wishlist_page.dart';
import 'profile_page.dart';
import 'spot_detail_page.dart';
import '../widgets/app_bottom_nav.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    const MapContent(),
    const ExplorePage(),
    const WishlistPage(),
    ProfilePage(onOpenTab: (i) => setState(() => _selectedIndex = i)),
  ];

  @override
  void initState() {
    super.initState();
    openProfile.addListener(_showProfile);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<SpotProvider>().listenUserSpots(user.uid);
      }
    });
  }

  void _showProfile() => setState(() => _selectedIndex = 3);

  @override
  void dispose() {
    openProfile.removeListener(_showProfile);
    super.dispose();
  }

  Future<void> _openAddSpot() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddSpotPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: const TopBar(),
      body: PageFrame(child: _pages[_selectedIndex]),
      bottomNavigationBar: AppBottomNav(
        index: _selectedIndex < 2 ? _selectedIndex : _selectedIndex + 1,
        onTap: (index) {
          if (index == 2) {
            _openAddSpot();
            return;
          }
          setState(() => _selectedIndex = index < 2 ? index : index - 1);
        },
      ),
    );
  }
}

class MapContent extends StatefulWidget {
  const MapContent({super.key});

  @override
  State<MapContent> createState() => _MapContentState();
}

class _MapContentState extends State<MapContent> with SearchAware<MapContent> {
  static const _green = Color(0xFF17C995);

  final _map = MapController();
  bool _satellite = false;
  Position? _position;
  SpotModel? _selected;

  @override
  void initState() {
    super.initState();
    searchSubmitted.addListener(_jump);
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _satellite = p.getBool('satellite') ?? false);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SpotProvider>().listenPublishedSpots();
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<WishlistProvider>().listenWishlist(user.uid);
      }
    });
  }

  @override
  void dispose() {
    searchSubmitted.removeListener(_jump);
    super.dispose();
  }

  // Enter di kolom pencarian: lompat ke hasil pertama.
  void _jump() {
    final q = searchController.text.toLowerCase().trim();
    if (q.isEmpty) return;
    for (final s in context.read<SpotProvider>().publishedSpots) {
      if ('${s.title} ${s.address}'.toLowerCase().contains(q)) {
        _select(s, MediaQuery.sizeOf(context).width >= 900);
        return;
      }
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _locate() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() => _position = p);
      _map.move(LatLng(p.latitude, p.longitude), 15);
    } catch (e) {
      _message('Gagal mendapatkan lokasi: $e');
    }
  }

  String? _distance(SpotModel s) {
    final p = _position;
    if (p == null) return null;
    final m = Geolocator.distanceBetween(
      p.latitude,
      p.longitude,
      s.latitude,
      s.longitude,
    );
    return m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1)} km';
  }

  Future<void> _openMaps(SpotModel s) async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1'
      '&query=${s.latitude},${s.longitude}',
    );
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      _message('Tidak bisa membuka Maps.');
    }
  }

  Widget _detail(BuildContext context, SpotModel s) {
    final saved = context.watch<WishlistProvider>().isSaved(s.id);
    final info = [
      ('ISO', s.iso),
      ('Shutter', s.shutterSpeed),
      ('Aperture', s.aperture),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final height = math.max(c.maxHeight, 580.0);
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: c.maxWidth,
            height: height,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      spotImage(s.imageUrls.firstOrNull),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                          ),
                          onPressed: () {
                            if (MediaQuery.sizeOf(context).width < 900) {
                              Navigator.pop(context);
                            } else {
                              setState(() => _selected = null);
                            }
                          },
                          icon: const Icon(Icons.close, color: navy),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(24, FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [s.address, ?_distance(s)].join(' • '),
                        style: ts(13, FontWeight.w500, blue),
                      ),
                      UploaderName(userId: s.userId),
                      const SizedBox(height: 10),
                      Text(
                        s.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: softMint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            for (final (label, value) in info)
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(label, style: ts(12, FontWeight.w700)),
                                    Text(value ?? '-', style: ts(12)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () => _openMaps(s),
                        icon: const Icon(Icons.near_me_outlined),
                        label: const Text('Open in Maps'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => toggleWishlist(context, s.id, saved),
                        icon: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_border,
                        ),
                        label: Text(saved ? 'Saved' : 'Add to Wishlist'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SpotDetailPage(spot: s),
                          ),
                        ),
                        child: const Text('Lihat detail lengkap'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _select(SpotModel s, bool wide) {
    setState(() => _selected = s);
    _map.move(LatLng(s.latitude, s.longitude), 15);
    if (wide) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Colors.white,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      builder: (_) => Builder(builder: (sheet) => _detail(sheet, s)),
    );
  }

  Widget _button(IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: IconButton.filled(
      style: IconButton.styleFrom(backgroundColor: Colors.white),
      onPressed: onTap,
      icon: Icon(icon, color: navy),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SpotProvider>();
    final q = searchController.text.toLowerCase().trim();
    final spots = provider.publishedSpots
        .where(
          (s) =>
              '${s.title} ${s.address} ${s.category}'.toLowerCase().contains(q),
        )
        .toList();
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final selected = _selected;

    final map = Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: const LatLng(-2.5, 118),
            initialZoom: MediaQuery.sizeOf(context).width < 600 ? 3.5 : 5,
            minZoom: 3,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: _satellite
                  ? 'https://server.arcgisonline.com/ArcGIS/rest/services/'
                        'World_Imagery/MapServer/tile/{z}/{y}/{x}'
                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.spothunt',
            ),
            MarkerLayer(
              markers: [
                for (final s in spots)
                  Marker(
                    point: LatLng(s.latitude, s.longitude),
                    width: 46,
                    height: 46,
                    child: GestureDetector(
                      onTap: () => _select(s, wide),
                      child: CircleAvatar(
                        backgroundColor: selected?.id == s.id ? navy : _green,
                        child: const Icon(
                          Icons.photo_camera,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                if (_position != null)
                  Marker(
                    point: LatLng(_position!.latitude, _position!.longitude),
                    child: const Icon(Icons.my_location, color: Colors.blue),
                  ),
              ],
            ),
            SimpleAttributionWidget(
              source: Text(
                _satellite ? 'Esri, Maxar' : 'OpenStreetMap contributors',
              ),
            ),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: Colors.white,
              selectedBackgroundColor: mint,
            ),
            segments: const [
              ButtonSegment(value: false, label: Text('Map')),
              ButtonSegment(value: true, label: Text('Satellite')),
            ],
            selected: {_satellite},
            onSelectionChanged: (v) => setState(() => _satellite = v.first),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 40,
          child: Column(
            children: [
              _button(Icons.my_location, _locate),
              _button(
                Icons.add,
                () => _map.move(_map.camera.center, _map.camera.zoom + 1),
              ),
              _button(
                Icons.remove,
                () => _map.move(_map.camera.center, _map.camera.zoom - 1),
              ),
            ],
          ),
        ),
        if (provider.errorMessage != null)
          Positioned(
            left: 12,
            right: 70,
            bottom: 40,
            child: Material(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Gagal memuat spot: ${provider.errorMessage}'),
              ),
            ),
          ),
      ],
    );

    Widget rounded(Widget child) => Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(20),
      child: child,
    );

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            const SearchField(),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: rounded(map)),
                  if (wide)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      child: SizedBox(
                        width: selected == null ? 0 : 392,
                        child: selected == null
                            ? null
                            : Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                        opacity: anim,
                                        child: SlideTransition(
                                          position: Tween(
                                            begin: const Offset(0.15, 0),
                                            end: Offset.zero,
                                          ).animate(anim),
                                          child: child,
                                        ),
                                      ),
                                  child: KeyedSubtree(
                                    key: ValueKey(selected.id),
                                    child: rounded(_detail(context, selected)),
                                  ),
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
