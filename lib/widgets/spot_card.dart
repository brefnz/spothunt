import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import '../theme/app_theme.dart';

class SpotCard extends StatelessWidget {
  const SpotCard({super.key, required this.spot, required this.onTap});

  final SpotModel spot;
  final VoidCallback onTap;

  Future<void> _toggle(BuildContext context, bool saved) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    final wishlist = context.read<WishlistProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (saved) {
        await wishlist.removeWishlist(userId: user.uid, spotId: spot.id);
      } else {
        await wishlist.addWishlist(userId: user.uid, spotId: spot.id);
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui wishlist.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<WishlistProvider>().isSaved(spot.id);
    const placeholder = ColoredBox(
      color: AppTheme.surface,
      child: Center(child: Icon(Icons.photo_camera_outlined)),
    );

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (spot.imageUrls.isEmpty)
                    placeholder
                  else
                    Image.network(
                      spot.imageUrls.first,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.background,
                      ),
                      onPressed: () => _toggle(context, saved),
                      icon: Icon(
                        saved ? Icons.favorite : Icons.favorite_border,
                        color: AppTheme.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            spot.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontSize: 14),
          ),
          Text(
            spot.address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
