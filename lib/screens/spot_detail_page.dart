import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/firestore_service.dart';
import 'edit_spot_page.dart';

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

  static const Color primaryColor = Color(0xFF263746);
  static const Color accentColor = Color(0xFFE6A84C);
  static const Color backgroundColor = Color(0xFFF8F7F4);

  @override
  void initState() {
    super.initState();
    _currentSpot = widget.spot;
    _uploaderFuture = _firestoreService.getUser(widget.spot.userId);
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

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Widget _buildImagePlaceholder({double height = 220, double? width}) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(
        Icons.image_not_supported_outlined,
        size: 45,
        color: Colors.grey,
      ),
    );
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
                child: Image.network(
                  imageUrl,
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: primaryColor,
      ),
    );
  }

  Widget _buildCameraInfo(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accentColor, size: 22),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget _buildUploaderCard() {
    return FutureBuilder<UserModel?>(
      future: _uploaderFuture,
      builder: (context, snapshot) {
        String uploaderName = 'Pengguna SpotHunt';

        if (snapshot.hasData && snapshot.data != null) {
          final name = snapshot.data!.displayName.trim();

          if (name.isNotEmpty) {
            uploaderName = name;
          }
        }

        return _buildCard(
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5EBDD),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: primaryColor,
                  size: 27,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Diunggah oleh',
                      style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      snapshot.connectionState == ConnectionState.waiting
                          ? 'Memuat nama...'
                          : uploaderName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Kontributor SpotHunt',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final spot = _currentSpot;
    final user = context.watch<AuthProvider>().user;
    final isOwner = user != null && user.uid == spot.userId;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Detail Spot',
          style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
        ),
        backgroundColor: backgroundColor,
        foregroundColor: primaryColor,
        elevation: 0,
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Edit Spot',
              onPressed: _openEditPage,
              icon: const Icon(Icons.edit_outlined, color: primaryColor),
            ),
          Consumer<WishlistProvider>(
            builder: (context, wishlistProvider, child) {
              final isSaved = wishlistProvider.isSaved(spot.id);

              return IconButton(
                tooltip: isSaved ? 'Hapus dari favorit' : 'Simpan ke favorit',
                onPressed: _isProcessing ? null : _toggleWishlist,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        isSaved ? Icons.bookmark : Icons.bookmark_border,
                        color: accentColor,
                        size: 28,
                      ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: spot.imageUrls.isNotEmpty
                  ? () => _showFullImage(spot.imageUrls.first)
                  : null,
              child: Stack(
                children: [
                  if (spot.imageUrls.isNotEmpty)
                    Image.network(
                      spot.imageUrls.first,
                      width: double.infinity,
                      height: 260,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildImagePlaceholder(height: 260);
                      },
                    )
                  else
                    _buildImagePlaceholder(height: 260),
                  if (spot.imageUrls.isNotEmpty)
                    Positioned(
                      right: 15,
                      bottom: 15,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.zoom_in, color: Colors.white, size: 17),
                            SizedBox(width: 5),
                            Text(
                              'Lihat foto',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9C7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      spot.category,
                      style: const TextStyle(
                        color: Color(0xFF9B681E),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    spot.title,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: accentColor,
                        size: 21,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          spot.address,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.blueGrey,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildUploaderCard(),
                  const SizedBox(height: 24),
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle('Deskripsi Spot'),
                        const SizedBox(height: 12),
                        Text(
                          spot.description.isNotEmpty
                              ? spot.description
                              : 'Belum ada deskripsi untuk spot ini.',
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.7,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle('Informasi Fotografi'),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _buildCameraInfo(
                              'ISO',
                              spot.iso ?? '-',
                              Icons.camera_alt_outlined,
                            ),
                            const SizedBox(width: 10),
                            _buildCameraInfo(
                              'Shutter Speed',
                              spot.shutterSpeed ?? '-',
                              Icons.shutter_speed,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _buildCameraInfo(
                              'Aperture',
                              spot.aperture ?? '-',
                              Icons.camera,
                            ),
                            const SizedBox(width: 10),
                            _buildCameraInfo(
                              'Waktu Terbaik',
                              spot.bestTime ?? '-',
                              Icons.wb_sunny_outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (spot.imageUrls.length > 1) ...[
                    const SizedBox(height: 24),
                    _buildSectionTitle('Dokumentasi Foto'),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 125,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: spot.imageUrls.length,
                        separatorBuilder: (context, index) {
                          return const SizedBox(width: 12);
                        },
                        itemBuilder: (context, index) {
                          return GestureDetector(
                            onTap: () {
                              _showFullImage(spot.imageUrls[index]);
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                spot.imageUrls[index],
                                width: 155,
                                height: 125,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildImagePlaceholder(
                                    width: 155,
                                    height: 125,
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: Consumer<WishlistProvider>(
                      builder: (context, wishlistProvider, child) {
                        final isSaved = wishlistProvider.isSaved(spot.id);

                        return ElevatedButton.icon(
                          onPressed: _isProcessing ? null : _toggleWishlist,
                          icon: Icon(
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                          ),
                          label: Text(
                            isSaved
                                ? 'Hapus dari Favorit'
                                : 'Simpan ke Favorit',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
