import 'package:flutter/material.dart';

/// Indeks: 0 Map, 1 Explore, 2 Add Spot, 3 Wishlist, 4 Profile.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const _navy = Color(0xFF12348C);
  static const _teal = Color(0xFF17C995);
  static const _mint = Color(0xFFBDF2E1);
  static const _line = Color(0xFFDCE7FB);

  static const _items = [
    (Icons.location_on_outlined, Icons.location_on, 'Map'),
    (Icons.explore_outlined, Icons.explore, 'Explore'),
    (Icons.add, Icons.add, 'Add Spot'),
    (Icons.favorite_border, Icons.favorite, 'Wishlist'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1432),
        child: _bar(context),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 76,
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: _line, width: 1.5),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++) Expanded(child: _item(i)),
          ],
        ),
      ),
    );
  }

  Widget _item(int i) {
    final (icon, activeIcon, label) = _items[i];
    final active = i == index;
    final color = active ? _teal : _navy;

    return InkWell(
      onTap: () => onTap(i),
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (i == 2)
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: _mint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: _navy, size: 30),
                )
              else
                SizedBox(
                  height: 34,
                  child: Icon(
                    active ? activeIcon : icon,
                    color: color,
                    size: 28,
                  ),
                ),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12.5,
                  color: color,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
          if (active)
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ColoredBox(color: _teal, child: SizedBox(height: 3)),
            ),
        ],
      ),
    );
  }
}
