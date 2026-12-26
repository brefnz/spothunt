import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'gear_page.dart';
import 'login_page.dart';
import '../widgets/spot_ui.dart' show spotImage;
import 'profile_actions.dart';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../models/spot_model.dart';
import '../providers/spot_provider.dart';
import '../providers/wishlist_provider.dart';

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

List<(IconData, Color, String, String)> _statsFor(BuildContext context) {
  final spots = context.watch<SpotProvider>().userSpots;
  final saved = context.watch<WishlistProvider>().wishlists.length;
  int count(String status) => spots.where((s) => s.status == status).length;
  return [
    (Icons.camera_alt_outlined, _teal, '${spots.length}', 'Total Spots\nAdded'),
    (Icons.favorite_border, _navy, '$saved', 'Wishlist\nSpots'),
    (
      Icons.location_on_outlined,
      _teal,
      '${count('published')}',
      'Published\nSpots',
    ),
    (
      Icons.schedule,
      const Color(0xFFFFC21F),
      '${count('pending')}',
      'Waiting\nReview',
    ),
  ];
}

String _ago(DateTime date) {
  final d = DateTime.now().difference(date);
  if (d.inDays > 0) return '${d.inDays} hari lalu';
  if (d.inHours > 0) return '${d.inHours} jam lalu';
  return '${d.inMinutes} menit lalu';
}

Widget _avatar(double size) {
  final url = FirebaseAuth.instance.currentUser?.photoURL;
  return CircleAvatar(
    radius: size / 2,
    backgroundColor: _mint,
    backgroundImage: url == null ? null : NetworkImage(url),
    child: url == null
        ? Icon(Icons.person, color: _navy, size: size * 0.6)
        : null,
  );
}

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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal keluar dari akun: $e')));
    }
  }

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _action(BuildContext context, String name) {
    switch (name) {
      case 'Notification Settings':
        showNotificationSettings(context);
      case 'Privacy Settings':
        showPrivacy(context);
      case 'App Preferences':
        showAppPreferences(context);
      default:
        _open(context, const MySpotsPage());
    }
  }

  @override
  Widget build(BuildContext context) {
    // Dibangun ulang saat nama atau foto berubah.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, _) => _Loader(child: _content(context)),
    );
  }

  Widget _content(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = FirebaseAuth.instance.currentUser;
    final authName = user?.displayName;
    final name = authName == null || authName.isEmpty
        ? (user?.email?.split('@').first ?? 'Pengguna')
        : authName;

    return ColoredBox(
      color: _bg,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 900 && c.maxWidth > c.maxHeight
              ? _wide(context, name, auth.isLoading, c.biggest)
              : SingleChildScrollView(
                  child: _narrow(context, name, auth.isLoading, c.maxWidth),
                ),
        ),
      ),
    );
  }

  /// Layar lebar: mengisi seluruh area, diskalakan supaya muat tanpa scroll.
  Widget _wide(BuildContext context, String name, bool loading, Size area) {
    final scale = math.min(area.width / 1300, area.height / 745);
    const gap = SizedBox(width: 16, height: 14);

    return FittedBox(
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: SizedBox(
          width: area.width / scale,
          height: area.height / scale,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 324, child: _sidebar(context, name, loading)),
                gap,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 179,
                        child: _banner(context, name, true),
                      ),
                      gap,
                      SizedBox(
                        height: 111,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < 4; i++) ...[
                              if (i > 0) gap,
                              Expanded(child: _stat(context, i)),
                            ],
                          ],
                        ),
                      ),
                      gap,
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _chartCard(context)),
                            gap,
                            Expanded(child: _recentCard(context)),
                          ],
                        ),
                      ),
                      gap,
                      _settings(context, true),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// HP: kartu akun, statistik 2x2, menu ringkas, lalu aktivitas.
  Widget _narrow(
    BuildContext context,
    String name,
    bool loading,
    double width,
  ) {
    const gap = SizedBox(height: 12);
    final half = (width - 10) / 2;

    Widget item(IconData icon, String label, VoidCallback onTap) => ListTile(
      dense: true,
      leading: Icon(icon, color: _navy),
      title: Text(label, style: _t(14, FontWeight.w700)),
      trailing: const Icon(Icons.chevron_right, color: _navy),
      onTap: onTap,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: _box(),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                InkWell(
                  onTap: () => changePhoto(context),
                  child: Stack(
                    children: [
                      _avatar(68),
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.camera_alt_outlined,
                            size: 15,
                            color: _navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _t(18, FontWeight.w800),
                      ),
                      Text(
                        'Photographer Enthusiast',
                        style: _t(12, FontWeight.w500, _blue),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profil',
                  onPressed: () => editName(context),
                  icon: const Icon(Icons.edit_outlined, color: _navy),
                ),
              ],
            ),
          ),
          gap,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < 4; i++)
                SizedBox(width: half, height: 84, child: _stat(context, i)),
            ],
          ),
          gap,
          Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: _line, width: 1.5),
            ),
            child: Column(
              children: [
                item(
                  Icons.favorite_border,
                  'My Wishlist',
                  () => onOpenTab?.call(2),
                ),
                item(
                  Icons.location_on_outlined,
                  'My Spots',
                  () => _open(context, const MySpotsPage()),
                ),
                item(
                  Icons.camera_alt_outlined,
                  'My Gear',
                  () => _open(context, const GearPage()),
                ),
                item(
                  Icons.settings_outlined,
                  'Settings',
                  () => showSettings(context),
                ),
                item(
                  Icons.help_outline,
                  'Help & Support',
                  () => showHelp(context),
                ),
              ],
            ),
          ),
          gap,
          SizedBox(height: 240, child: _chartCard(context)),
          gap,
          SizedBox(height: 286, child: _recentCard(context)),
          gap,
          OutlinedButton.icon(
            onPressed: loading ? null : () => _logout(context),
            icon: const Icon(Icons.logout),
            label: Text(loading ? 'Logging out...' : 'Log Out'),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(BuildContext context, String name, bool loading) {
    Widget menu(
      IconData icon,
      String label,
      VoidCallback onTap, [
      bool active = false,
    ]) => Padding(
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
                  style: _t(18, active ? FontWeight.w700 : FontWeight.w500),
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
              _avatar(152),
              Positioned(
                right: -2,
                bottom: -2,
                child: InkWell(
                  onTap: () => changePhoto(context),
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
          menu(
            Icons.person_outline,
            'My Profile',
            () => editName(context),
            true,
          ),
          menu(Icons.favorite_border, 'My Wishlist', () => onOpenTab?.call(2)),
          menu(
            Icons.location_on_outlined,
            'My Spots',
            () => _open(context, const MySpotsPage()),
          ),
          menu(Icons.camera_alt_outlined, 'My Gear', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GearPage()),
            );
          }),
          menu(
            Icons.settings_outlined,
            'Settings',
            () => showSettings(context),
          ),
          menu(Icons.help_outline, 'Help & Support', () => showHelp(context)),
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
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _box(24, _mint),
      child: Stack(
        children: [
          if (art)
            Positioned(
              right: 30,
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
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, int i) {
    final (icon, color, value, label) = _statsFor(context)[i];
    return Container(
      decoration: _box(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
            onTap: () => _action(context, action),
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
        _title(context, Icons.bar_chart, 'My Activity'),
        const SizedBox(height: 16),
        Expanded(
          child: SizedBox(
            width: double.infinity,
            child: CustomPaint(
              painter: _ChartPainter(context.watch<SpotProvider>().userSpots),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _recentCard(BuildContext context) {
    final recent = [...context.watch<SpotProvider>().userSpots]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Container(
      decoration: _box(),
      padding: const EdgeInsets.fromLTRB(20, 16, 22, 0),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: _title(context, Icons.schedule, 'Recent Activities'),
          ),
          if (recent.isEmpty)
            Expanded(
              child: Center(child: Text('Belum ada aktivitas.', style: _t(15))),
            ),
          for (var i = 0; i < recent.length && i < 3; i++) ...[
            const Divider(height: 1, color: _line),
            SizedBox(
              height: 74,
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 95,
                      height: 63,
                      child: _thumb(recent[i]),
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final line in [
                          ('Added a new spot', _t(16)),
                          (recent[i].title, _t(16, FontWeight.w700)),
                          (
                            _ago(recent[i].createdAt),
                            _t(13, FontWeight.w500, _blue),
                          ),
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
  }

  Widget _thumb(SpotModel spot) {
    return spotImage(spot.imageUrls.firstOrNull);
  }

  Widget _settings(BuildContext context, bool horizontal) {
    Widget tile(IconData icon, String title, String subtitle) => Material(
      color: const Color(0xFFF2F6FF),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: () => _action(context, title),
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
      tile(
        Icons.notifications_none,
        'Notification Settings',
        'Manage your notifications',
      ),
      tile(Icons.shield_outlined, 'Privacy Settings', 'Control your data'),
      tile(
        Icons.palette_outlined,
        'App Preferences',
        'Customize your experience',
      ),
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
  _ChartPainter(this.spots);

  final List<SpotModel> spots;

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

    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final dates = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final activity = [
      for (final d in dates)
        spots
            .where((s) => DateUtils.isSameDay(s.createdAt, d))
            .length
            .toDouble(),
    ];
    final highest = activity.reduce((a, b) => a > b ? a : b);
    final maxY = highest <= 3 ? 3 : (highest / 3).ceil() * 3;
    double x(int i) => left + (right - left) * i / 6;
    double y(double v) => bottom - (bottom - top) * v / maxY;

    final grid = Paint()
      ..color = _line
      ..strokeWidth = 1;
    for (var v = 0; v <= maxY; v += maxY ~/ 3) {
      final dy = y(v.toDouble());
      canvas.drawLine(Offset(left, dy), Offset(right, dy), grid);
      _label(canvas, '$v', Offset(12, dy));
    }
    for (var i = 0; i < 7; i++) {
      canvas.drawLine(Offset(x(i), top), Offset(x(i), bottom), grid);
      _label(canvas, names[dates[i].weekday - 1], Offset(x(i), bottom + 20));
    }

    final path = Path()..moveTo(x(0), y(activity[0]));
    for (var i = 1; i < 7; i++) {
      final mid = (x(i - 1) + x(i)) / 2;
      path.cubicTo(
        mid,
        y(activity[i - 1]), //
        mid,
        y(activity[i]), //
        x(i),
        y(activity[i]),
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
      final p = Offset(x(i), y(activity[i]));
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
  bool shouldRepaint(_ChartPainter oldDelegate) => true;
}

class _Loader extends StatefulWidget {
  const _Loader({required this.child});

  final Widget child;

  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      if (user == null) return;
      context.read<SpotProvider>().listenUserSpots(user.uid);
      context.read<WishlistProvider>().listenWishlist(user.uid);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
