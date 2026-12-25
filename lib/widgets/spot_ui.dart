import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import '../screens/spot_detail_page.dart';

const navy = Color(0xFF0C2A7A);
const blue = Color(0xFF3553A4);
const mint = Color(0xFFBDF2E1);
const softMint = Color(0xFFDDF8F1);
const line = Color(0xFFDCE7FB);
const pageBg = Color(0xFFF7FCFF);

TextStyle ts(double size, [FontWeight w = FontWeight.w500, Color c = navy]) =>
    GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: w, color: c);

/// Header logo + search, judul halaman, lalu isi.
class SpotScaffold extends StatelessWidget {
  const SpotScaffold({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onSearch,
    required this.actions,
    required this.child,
  });

  final IconData icon;
  final String title, subtitle;
  final ValueChanged<String> onSearch;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return ColoredBox(
      color: pageBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Image.asset('assets/images/profile/logo.png', width: 52),
                  const SizedBox(width: 8),
                  if (wide) ...[
                    Text('SpotHunt\nCamera', style: ts(16, FontWeight.w800)),
                    const SizedBox(width: 32),
                  ],
                  Expanded(
                    child: TextField(
                      onChanged: onSearch,
                      style: ts(14),
                      decoration: const InputDecoration(
                        hintText: 'Search location...',
                        prefixIcon: Icon(Icons.search, color: navy),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: mint,
                    child: Icon(icon, color: navy, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: ts(24, FontWeight.w800)),
                        Text(subtitle, style: ts(13, FontWeight.w500, blue)),
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
              const SizedBox(height: 16),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class SpotTile extends StatelessWidget {
  const SpotTile({super.key, required this.spot});

  final SpotModel spot;

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<WishlistProvider>().isSaved(spot.id);
    const empty = ColoredBox(
      color: softMint,
      child: Center(child: Icon(Icons.photo_camera_outlined, color: navy)),
    );

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: line, width: 1.5),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SpotDetailPage(spot: spot)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  spot.imageUrls.isEmpty
                      ? empty
                      : Image.network(
                          spot.imageUrls.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => empty,
                        ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      onPressed: () => toggleWishlist(context, spot.id, saved),
                      icon: Icon(
                        saved ? Icons.favorite : Icons.favorite_border,
                        color: saved ? const Color(0xFFE5384F) : navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spot.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(14, FontWeight.w800),
                  ),
                  Text(
                    spot.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(12, FontWeight.w500, blue),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: softMint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      spot.category,
                      maxLines: 1,
                      style: ts(11, FontWeight.w700),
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

SliverGridDelegate spotGrid(bool list) =>
    SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: list ? 900 : 320,
      mainAxisExtent: 260,
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
    );

Widget viewToggle(bool list, ValueChanged<bool> onChanged) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final v in [false, true])
      IconButton(
        style: IconButton.styleFrom(
          backgroundColor: list == v ? mint : Colors.white,
        ),
        onPressed: () => onChanged(v),
        icon: Icon(v ? Icons.format_list_bulleted : Icons.grid_view, color: navy),
      ),
  ],
);

Future<void> toggleWishlist(
  BuildContext context,
  String spotId,
  bool saved,
) async {
  final user = context.read<AuthProvider>().user;
  if (user == null) return;
  final wishlist = context.read<WishlistProvider>();
  final messenger = ScaffoldMessenger.of(context);
  try {
    saved
        ? await wishlist.removeWishlist(userId: user.uid, spotId: spotId)
        : await wishlist.addWishlist(userId: user.uid, spotId: spotId);
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Gagal memperbarui wishlist.')),
    );
  }
}
