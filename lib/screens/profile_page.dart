import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'gear_page.dart';
import 'login_page.dart';

const _navy = Color(0xFF0C2A7A);
const _blue = Color(0xFF3553A4);
const _teal = Color(0xFF17C995);
const _mint = Color(0xFFDDF8F1);
const _line = Color(0xFFDCE7FB);
const _bg = Color(0xFFF7FCFF);
const _asset = 'assets/images/profile';

TextStyle _t(double size, [FontWeight w = FontWeight.w500, Color c = _navy]) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: 1.3,
    );

BoxDecoration _box([double radius = 22, Color color = Colors.white]) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _line, width: 1.5),
    );

/// Data tampilan (sesuai desain). Ganti dengan data provider saat integrasi.
const _demoName = 'Silfika Sudrajat';
const _stats = [
  (Icons.camera_alt_outlined, _teal, '24', 'Total Spots\nAdded'),
  (Icons.favorite_border, _navy, '12', 'Wishlist\nSpots'),
  (Icons.location_on_outlined, _teal, '48 km', 'Total Distance\nExplored'),
  (Icons.star_rounded, Color(0xFFFFC21F), '4.7', 'Your Rating\n(From 120 reviews)'),
];
const _recent = [
  ('Added a new spot', 'Kota Tua', '2 hours ago'),
  ('Saved to wishlist', 'Monas National Monument', '1 day ago'),
  ('Explored a new spot', 'Taman Suropati', '2 days ago'),
];
const _activity = [3.6, 7.4, 9.9, 6.6, 7.7, 6.8, 12.3];

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.onOpenTab});

  /// Pindah tab di MapPage: 0 Map, 1 Explore, 2 Wishlist, 3 Profile.
  final ValueChanged<int>? onOpenTab;

  Future<void> _logout(BuildContext context) async {
    try {
      await context.read<AuthProvider>().logout();
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal keluar dari akun: $e')));
    }
  }

  void _soon(BuildContext context, String name) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$name belum tersedia')));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final authName = auth.user?.displayName;
    final name = authName == null || authName.isEmpty ? _demoName : authName;

    return ColoredBox(
      color: _bg,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            child: c.maxWidth >= 1000
                ? _wide(context, name, auth.isLoading)
                : _narrow(context, name, auth.isLoading, c.maxWidth),
          ),
        ),
      ),
    );
  }

  /// Desktop/tablet lebar: kanvas 1672 px (ukuran desain) yang diskalakan.
  Widget _wide(BuildContext context, String name, bool loading) {
    Widget at(double x, double y, double w, double h, Widget child) =>
        Positioned(left: x, top: y, width: w, height: h, child: child);

    return FittedBox(
      fit: BoxFit.fitWidth,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: SizedBox(
          width: 1672,
          height: 840,
          child: Stack(
            children: [
              at(50, 18, 90, 68, Image.asset('$_asset/logo.png')),
              at(149, 27, 170, 56,
                  Text('SpotHunt\nCamera', style: _t(21, FontWeight.w800))),
              at(345, 25, 827, 55, _search(context)),
              at(1484, 30, 50, 50, _bell(context)),
              at(1552, 24, 100, 60, _topAvatar()),
              at(42, 103, 324, 701, _sidebar(context, name, loading)),
              at(383, 103, 1250, 179, _banner(context, name, true)),
              at(388, 296, 278, 111, _stat(0)),
              at(682, 296, 259, 111, _stat(1)),
              at(957, 296, 323, 111, _stat(2)),
              at(1296, 296, 334, 111, _stat(3)),
              at(388, 422, 596, 286, _chartCard(context)),
              at(999, 422, 632, 286, _recentCard(context)),
              at(388, 721, 1243, 109, _settings(context, true)),
            ],
          ),
        ),
      ),
    );
  }

  /// HP: bagian yang sama disusun vertikal.
  Widget _narrow(
    BuildContext context,
    String name,
    bool loading,
    double width,
  ) {
    const gap = SizedBox(height: 14);
    final half = (width - 32 - 12) / 2;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset('$_asset/logo.png', width: 52),
              const SizedBox(width: 8),
              Expanded(
                child: Text('SpotHunt\nCamera', style: _t(16, FontWeight.w800)),
              ),
              _bell(context),
              _topAvatar(),
            ],
          ),
          gap,
          SizedBox(height: 52, child: _search(context)),
          gap,
          SizedBox(height: 180, child: _banner(context, name, width >= 600)),
          gap,
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < _stats.length; i++)
                SizedBox(width: half, height: 100, child: _stat(i)),
            ],
          ),
          gap,
          SizedBox(height: 286, child: _chartCard(context)),
          gap,
          SizedBox(height: 286, child: _recentCard(context)),
          gap,
          _settings(context, false),
          gap,
          SizedBox(height: 701, child: _sidebar(context, name, loading)),
        ],
      ),
    );
  }

  Widget _search(BuildContext context) => Container(
    decoration: _box(30),
    padding: const EdgeInsets.symmetric(horizontal: 22),
    child: Row(
      children: [
        const Icon(Icons.search, color: _navy, size: 28),
        const SizedBox(width: 20),
        Expanded(
          child: TextField(
            style: _t(16),
            decoration: InputDecoration.collapsed(
              hintText: 'Search location...',
              hintStyle: _t(16, FontWeight.w500, _blue),
            ).copyWith(
              filled: false,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        InkWell(
          onTap: () => _soon(context, 'Filter'),
          child: const Icon(Icons.tune, color: _navy, size: 28),
        ),
      ],
    ),
  );

  Widget _bell(BuildContext context) => IconButton(
    tooltip: 'Notifikasi',
    onPressed: () => _soon(context, 'Notifikasi'),
    icon: const Icon(Icons.notifications_none, color: _navy, size: 34),
  );

  Widget _topAvatar() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset('$_asset/avatar.png', width: 60, height: 60),
      const Icon(Icons.keyboard_arrow_down, color: _navy, size: 28),
    ],
  );

  Widget _sidebar(BuildContext context, String name, bool loading) {
    Widget menu(IconData icon, String label, VoidCallback onTap,
            [bool active = false]) =>
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Material(
            color: active ? _mint : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 47,
                child: Row(
                  children: [
                    const SizedBox(width: 24),
                    Icon(icon, color: _navy, size: 28),
                    const SizedBox(width: 24),
                    Text(
                      label,
                      style: _t(
                        18,
                        active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

    final handle = name.toLowerCase().replaceAll(RegExp(r'\s+'), '');

    return Container(
      decoration: _box(28),
      child: Column(
        children: [
          const SizedBox(height: 17),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Image.asset('$_asset/avatar_large.png', width: 152, height: 152),
              Positioned(
                right: -2,
                bottom: -2,
                child: InkWell(
                  onTap: () => _soon(context, 'Ganti foto'),
                  child: const CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.camera_alt_outlined, color: _navy),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(23, FontWeight.w800),
          ),
          Text('@$handle', style: _t(16, FontWeight.w500, _blue)),
          const SizedBox(height: 12),
          Container(
            height: 46,
            width: 260,
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(23),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.stars, color: Color(0xFF087F68), size: 22),
                const SizedBox(width: 10),
                Text('Photographer Enthusiast', style: _t(15)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          menu(Icons.person_outline, 'My Profile', () {}, true),
          menu(Icons.favorite_border, 'My Wishlist', () => onOpenTab?.call(2)),
          menu(Icons.location_on_outlined, 'My Spots',
              () => _soon(context, 'My Spots')),
          menu(Icons.camera_alt_outlined, 'My Gear', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GearPage()),
            );
          }),
          menu(Icons.settings_outlined, 'Settings',
              () => _soon(context, 'Settings')),
          menu(Icons.help_outline, 'Help & Support',
              () => _soon(context, 'Help & Support')),
          const Divider(height: 17, indent: 30, endIndent: 20, color: _line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: OutlinedButton.icon(
              onPressed: loading ? null : () => _logout(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: _navy,
                side: const BorderSide(color: _line, width: 1.5),
              ),
              icon: const Icon(Icons.logout),
              label: Text(
                loading ? 'Logging out...' : 'Log Out',
                style: _t(16, FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(BuildContext context, String name, bool art) {
    Widget toggle(IconData icon, bool active) => Container(
      width: 64,
      height: 54,
      decoration: BoxDecoration(
        color: active ? const Color(0xFFBDF2E1) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, color: _navy, size: 32),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _box(24, _mint),
      child: Stack(
        children: [
          if (art)
            Positioned(
              right: 150,
              top: 19,
              width: 460,
              height: 154,
              child: Image.asset('$_asset/banner.png'),
            ),
          Positioned(
            left: 42,
            top: 30,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,\n${name.split(' ').first}! 👋',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(36, FontWeight.w800).copyWith(height: 1.15),
                ),
                const SizedBox(height: 10),
                Text(
                  'Keep exploring and capture more amazing moments!',
                  maxLines: 2,
                  style: _t(17),
                ),
              ],
            ),
          ),
          if (art)
            Positioned(
              right: 16,
              top: 17,
              child: Row(
                children: [
                  toggle(Icons.grid_view_rounded, true),
                  toggle(Icons.format_list_bulleted, false),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _stat(int i) {
    final (icon, color, value, label) = _stats[i];
    return Container(
      decoration: _box(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Icon(icon, color: color, size: 52),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: _t(24, FontWeight.w800)),
                Text(label, style: _t(16, FontWeight.w500, _blue)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(
    BuildContext context,
    IconData icon,
    String title, [
    String? action,
    Color actionColor = _navy,
  ]) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 28),
        const SizedBox(width: 16),
        Expanded(child: Text(title, style: _t(19, FontWeight.w800))),
        if (action != null)
          InkWell(
            onTap: () => _soon(context, action),
            child: Row(
              children: [
                Text(action, style: _t(17, FontWeight.w700, actionColor)),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward, color: actionColor),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chartCard(BuildContext context) => Container(
    decoration: _box(),
    padding: const EdgeInsets.fromLTRB(24, 18, 22, 12),
    child: Column(
      children: [
        _title(context, Icons.bar_chart, 'My Activity', 'See More'),
        const SizedBox(height: 16),
        const Expanded(
          child: SizedBox(
            width: double.infinity,
            child: CustomPaint(painter: _ChartPainter()),
          ),
        ),
      ],
    ),
  );

  Widget _recentCard(BuildContext context) => Container(
    decoration: _box(),
    padding: const EdgeInsets.fromLTRB(20, 16, 22, 0),
    child: Column(
      children: [
        SizedBox(
          height: 40,
          child: _title(
            context,
            Icons.schedule,
            'Recent Activities',
            'See All',
            _teal,
          ),
        ),
        for (var i = 0; i < _recent.length; i++) ...[
          const Divider(height: 1, color: _line),
          SizedBox(
            height: 74,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    '$_asset/spot_${i + 1}.png',
                    width: 95,
                    height: 63,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 22),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in [
                        (_recent[i].$1, _t(16)),
                        (_recent[i].$2, _t(16, FontWeight.w700)),
                        (_recent[i].$3, _t(13, FontWeight.w500, _blue)),
                      ])
                        Text(
                          line.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: line.$2,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  Widget _settings(BuildContext context, bool horizontal) {
    Widget tile(IconData icon, String title, String subtitle) => Material(
      color: const Color(0xFFF2F6FF),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: () => _soon(context, title),
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: Colors.white,
                child: Icon(icon, color: _navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, style: _t(14, FontWeight.w700)),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(13.5, FontWeight.w500, _blue),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _navy, size: 30),
            ],
          ),
        ),
      ),
    );

    final tiles = [
      tile(Icons.notifications_none, 'Notification Settings',
          'Manage your notifications'),
      tile(Icons.shield_outlined, 'Privacy Settings', 'Control your data'),
      tile(Icons.palette_outlined, 'App Preferences',
          'Customize your experience'),
    ];

    return Container(
      decoration: _box(),
      padding: const EdgeInsets.fromLTRB(24, 8, 22, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _title(context, Icons.settings_outlined, 'Settings & Preferences'),
          const SizedBox(height: 6),
          if (horizontal)
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 13),
                  Expanded(child: tiles[i]),
                ],
              ],
            )
          else
            for (final t in tiles)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: t),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter();

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  void _label(Canvas canvas, String text, Offset center) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _t(14, FontWeight.w500, _blue)),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 58.0;
    const top = 10.0;
    final right = size.width - 18;
    final bottom = size.height - 34;
    double x(int i) => left + (right - left) * i / 6;
    double y(double v) => bottom - (bottom - top) * v / 15;

    final grid = Paint()
      ..color = _line
      ..strokeWidth = 1;
    for (var v = 0; v <= 15; v += 5) {
      final dy = y(v.toDouble());
      canvas.drawLine(Offset(left, dy), Offset(right, dy), grid);
      _label(canvas, '$v', Offset(12, dy));
    }
    for (var i = 0; i < 7; i++) {
      canvas.drawLine(Offset(x(i), top), Offset(x(i), bottom), grid);
      _label(canvas, _days[i], Offset(x(i), bottom + 20));
    }

    final path = Path()..moveTo(x(0), y(_activity[0]));
    for (var i = 1; i < 7; i++) {
      final mid = (x(i - 1) + x(i)) / 2;
      path.cubicTo(
        mid, y(_activity[i - 1]), //
        mid, y(_activity[i]), //
        x(i), y(_activity[i]),
      );
    }
    final area = Path.from(path)
      ..lineTo(x(6), bottom)
      ..lineTo(x(0), bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = _teal.withValues(alpha: 0.08));
    canvas.drawPath(
      path,
      Paint()
        ..color = _teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    for (var i = 0; i < 7; i++) {
      final p = Offset(x(i), y(_activity[i]));
      if (i == 6) {
        canvas.drawCircle(p, 14, Paint()..color = _mint);
        canvas.drawCircle(p, 8, Paint()..color = _teal);
      } else {
        canvas.drawCircle(p, 6, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          6,
          Paint()
            ..color = _teal
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) => false;
}
