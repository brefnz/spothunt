import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/sample_spots.dart';
import '../models/spot_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/firestore_service.dart';
import 'edit_spot_page.dart';
import '../widgets/spot_ui.dart';
import '../widgets/top_bar.dart';

class SpotDetailPage extends StatefulWidget {
  final SpotModel spot;

  const SpotDetailPage({super.key, required this.spot});

  @override
  State<SpotDetailPage> createState() => _SpotDetailPageState();
}

class _SpotDetailPageState extends State<SpotDetailPage> {
  bool _isProcessing = false;

  final FirestoreService _firestoreService = FirestoreService();
  late Future<UserModel?> _uploaderFuture;

  late SpotModel _currentSpot;

  @override
  void initState() {
    super.initState();
    _currentSpot = widget.spot;
    final sample = sampleUsers[widget.spot.userId];
    _uploaderFuture = sample == null
        ? _firestoreService.getUser(widget.spot.userId)
        : Future.value(
            UserModel(
              uid: widget.spot.userId,
              email: '',
              displayName: sample,
              createdAt: widget.spot.createdAt,
            ),
          );
  }

  Future<void> _openEditPage() async {
    final updatedSpot = await Navigator.push<SpotModel>(
      context,
      MaterialPageRoute(builder: (context) => EditSpotPage(spot: _currentSpot)),
    );

    if (!mounted || updatedSpot == null) return;

    setState(() {
      _currentSpot = updatedSpot;
    });
  }

  Future<void> _toggleWishlist() async {
    if (_isProcessing) return;

    final user = context.read<AuthProvider>().user;

    if (user == null) return;

    final wishlistProvider = context.read<WishlistProvider>();
    final alreadySaved = wishlistProvider.isSaved(_currentSpot.id);

    setState(() {
      _isProcessing = true;
    });

    try {
      if (alreadySaved) {
        await wishlistProvider.removeWishlist(
          userId: user.uid,
          spotId: _currentSpot.id,
        );
      } else {
        await wishlistProvider.addWishlist(
          userId: user.uid,
          spotId: _currentSpot.id,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            alreadySaved
                ? 'Spot dihapus dari favorit.'
                : 'Spot berhasil disimpan ke favorit.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _showFullImage(String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                child: Image(
                  image: spotProvider(imageUrl),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                      size: 60,
                    );
                  },
                ),
              ),
              Positioned(
                top: 30,
                right: 15,
                child: IconButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: line, width: 1.5),
    ),
    child: child,
  );

  Widget _info(IconData icon, String label, String? value) => Container(
    width: MediaQuery.sizeOf(context).width < 600 ? 130 : 160,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: softMint,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: navy),
        const SizedBox(height: 6),
        Text(label, style: ts(12, FontWeight.w500, blue)),
        Text(value ?? '-', style: ts(15, FontWeight.w800)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final spot = _currentSpot;
    final saved = context.watch<WishlistProvider>().isSaved(spot.id);
    final isOwner = context.watch<AuthProvider>().user?.uid == spot.userId;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final gallery = Column(
      children: [
        GestureDetector(
          onTap: spot.imageUrls.isEmpty
              ? null
              : () => _showFullImage(spot.imageUrls.first),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: wide ? 420 : 240,
              width: double.infinity,
              child: spotImage(spot.imageUrls.firstOrNull),
            ),
          ),
        ),
        if (spot.imageUrls.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 90,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final url in spot.imageUrls)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => _showFullImage(url),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(width: 120, child: spotImage(url)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
      ],
    );

    final details = Column(
      children: [
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Chip(label: Text(spot.category), backgroundColor: softMint),
              const SizedBox(height: 8),
              Text(spot.title, style: ts(28, FontWeight.w800)),
              const SizedBox(height: 4),
              Text(spot.address, style: ts(14, FontWeight.w500, blue)),
              const SizedBox(height: 12),
              Text(spot.description, style: ts(14)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/search/?api=1'
                        '&query=${spot.latitude},${spot.longitude}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.near_me_outlined),
                    label: const Text('Open in Maps'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isProcessing ? null : _toggleWishlist,
                    icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
                    label: Text(saved ? 'Tersimpan' : 'Add to Wishlist'),
                  ),
                  if (isOwner)
                    OutlinedButton.icon(
                      onPressed: _openEditPage,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                ],
              ),
            ],
          ),
        ),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Photography Info', style: ts(17, FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _info(Icons.iso, 'ISO', spot.iso),
                  _info(Icons.timer_outlined, 'Shutter', spot.shutterSpeed),
                  _info(Icons.camera, 'Aperture', spot.aperture),
                  _info(Icons.wb_sunny_outlined, 'Best Time', spot.bestTime),
                ],
              ),
            ],
          ),
        ),
        FutureBuilder<UserModel?>(
          future: _uploaderFuture,
          builder: (context, snapshot) => _card(
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: mint,
                  child: Icon(Icons.person, color: navy),
                ),
                const SizedBox(width: 12),
                Text(
                  'Dibagikan oleh ${snapshot.data?.displayName ?? 'SpotHunt'}',
                  style: ts(14, FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: pageBg,
      appBar: const TopBar(),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          vertical: 16,
          horizontal: math.max(
            16,
            (MediaQuery.sizeOf(context).width - 1400) / 2,
          ),
        ),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: gallery),
                  const SizedBox(width: 16),
                  Expanded(child: details),
                ],
              )
            : Column(children: [gallery, details]),
      ),
    );
  }
}
