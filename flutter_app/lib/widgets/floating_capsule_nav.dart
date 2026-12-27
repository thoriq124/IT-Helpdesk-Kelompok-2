import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class CapsuleNavItem {
  final String id;
  final String label;
  final IconData icon;
  final int badgeCount;

  const CapsuleNavItem({
    required this.id,
    required this.label,
    required this.icon,
    this.badgeCount = 0,
  });
}

class FloatingCapsuleNav extends StatelessWidget {
  final List<CapsuleNavItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  const FloatingCapsuleNav({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 6),
        child: Center(
          heightFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.capsuleBg,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x330B3159),
                      blurRadius: 18,
                      offset: Offset(0, 8))
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final item in items) _button(item),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(CapsuleNavItem item) {
    final active = activeId == item.id;
    final count = item.badgeCount;
    return Semantics(
      key: ValueKey(item.id),
      button: true,
      selected: active,
      label: count > 0 ? '${item.label}, $count baru' : item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(item.id),
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              tween: Tween(end: active ? 1.0 : 0.0),
              child: Padding(
                padding: const EdgeInsets.only(left: 7),
                child: Text(item.label,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600)),
              ),
              builder: (context, progress, label) =>
                  Stack(clipBehavior: Clip.none, children: [
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                      color: Color.lerp(AppColors.capsuleInactive,
                          AppColors.capsuleActive, progress),
                      borderRadius: BorderRadius.circular(999)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(item.icon, size: 22, color: Colors.white),
                    // Reveal text without changing the icon's constraints.
                    ClipRect(
                        child: Align(
                            widthFactor: progress,
                            child: Opacity(opacity: progress, child: label))),
                  ]),
                ),
                if (!active && count > 0)
                  Positioned(
                      top: -3,
                      right: -1,
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                  color: AppColors.capsuleBg, width: 1.5)),
                          child: Text(count > 99 ? '99+' : '$count',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class TechnicianNav extends StatelessWidget {
  final String activeId;
  final ValueChanged<String> onSelect;
  final int newCount;
  const TechnicianNav(
      {super.key,
      required this.activeId,
      required this.onSelect,
      required this.newCount});
  @override
  Widget build(BuildContext context) =>
      FloatingCapsuleNav(activeId: activeId, onSelect: onSelect, items: [
        const CapsuleNavItem(
            id: 'home', label: 'Beranda', icon: Icons.home_rounded),
        CapsuleNavItem(
            id: 'tasks',
            label: 'Tugas Saya',
            icon: Icons.assignment_outlined,
            badgeCount: newCount),
        const CapsuleNavItem(
            id: 'history', label: 'Riwayat', icon: Icons.history_rounded),
        const CapsuleNavItem(
            id: 'profile', label: 'Profil', icon: Icons.person_outline_rounded),
      ]);
}
