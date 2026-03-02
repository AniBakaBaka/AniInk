import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/glass_widgets.dart';

bool get isDesktopPlatform {
  if (kIsWeb) return false;
  return Platform.isWindows || Platform.isMacOS || Platform.isLinux;
}

class ShellPage extends StatelessWidget {
  final Widget child;

  const ShellPage({super.key, required this.child});

  static const _navItems = [
    _NavDef(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: '发现',
      path: '/home',
    ),
    _NavDef(
      icon: Icons.collections_bookmark_outlined,
      activeIcon: Icons.collections_bookmark_rounded,
      label: '书架',
      path: '/bookshelf',
    ),
    _NavDef(
      icon: Icons.history_outlined,
      activeIcon: Icons.history_rounded,
      label: '历史',
      path: '/history',
    ),
    _NavDef(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: '设置',
      path: '/settings',
    ),
  ];

  int _getIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    for (int i = 0; i < _navItems.length; i++) {
      if (location.startsWith(_navItems[i].path)) return i;
    }
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    context.go(_navItems[index].path);
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _getIndex(context);

    if (isDesktopPlatform) {
      return _DesktopShell(
        currentIndex: currentIndex,
        onTap: (i) => _onTap(context, i),
        items: _navItems,
        child: child,
      );
    }

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          child,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassBottomNav(
              currentIndex: currentIndex,
              onTap: (index) => _onTap(context, index),
              items: _navItems
                  .map((e) => GlassNavItem(
                        icon: e.icon,
                        activeIcon: e.activeIcon,
                        label: e.label,
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavDef {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String path;

  const _NavDef({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.path,
  });
}

// ─── Desktop Shell with Glass NavigationRail ────────────────────────────────
class _DesktopShell extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<_NavDef> items;
  final Widget child;

  const _DesktopShell({
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.child,
  });

  @override
  State<_DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<_DesktopShell> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final railWidth = _expanded ? 220.0 : 72.0;

    return Scaffold(
      body: Row(
        children: [
          // ── Glass Side Rail ──
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            width: railWidth,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              const Color(0xFF181B22).withOpacity(0.92),
                              const Color(0xFF141720).withOpacity(0.96),
                            ]
                          : [
                              Colors.white.withOpacity(0.88),
                              Colors.white.withOpacity(0.78),
                            ],
                    ),
                    border: Border(
                      right: BorderSide(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : Colors.black.withOpacity(0.06),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                              _expanded ? 16 : 0, 16, _expanded ? 16 : 0, 12),
                          child: _expanded
                              ? Align(
                                  alignment: Alignment.centerRight,
                                  child: _buildCollapseButton(isDark),
                                )
                              : Center(child: _buildCollapseButton(isDark)),
                        ),

                        // ── Nav Items ──
                        ...List.generate(widget.items.length, (index) {
                          final item = widget.items[index];
                          final isSelected = index == widget.currentIndex;
                          return _DesktopNavItem(
                            icon: isSelected ? item.activeIcon : item.icon,
                            label: item.label,
                            isSelected: isSelected,
                            expanded: _expanded,
                            onTap: () => widget.onTap(index),
                          );
                        }),

                        const Spacer(),

                        // ── Version badge ──
                        if (_expanded)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: isDark
                                    ? Colors.white.withOpacity(0.04)
                                    : Colors.black.withOpacity(0.03),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.auto_awesome_outlined,
                                      size: 14,
                                      color: isDark
                                          ? Colors.white24
                                          : Colors.black26),
                                  const SizedBox(width: 8),
                                  Text(
                                    'v1.0.0',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? Colors.white30
                                          : Colors.black26,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Content Area ──
          Expanded(child: widget.child),
        ],
      ),
    );
  }

  Widget _buildCollapseButton(bool isDark) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: isDark
              ? Colors.white.withOpacity(0.06)
              : Colors.black.withOpacity(0.04),
        ),
        child: Icon(
          _expanded
              ? Icons.menu_open_rounded
              : Icons.menu_rounded,
          size: 18,
          color: isDark ? Colors.white38 : Colors.black38,
        ),
      ),
    );
  }
}

// ─── Desktop Nav Item ───────────────────────────────────────────────────────
class _DesktopNavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool expanded;
  final VoidCallback onTap;

  const _DesktopNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.expanded,
    required this.onTap,
  });

  @override
  State<_DesktopNavItem> createState() => _DesktopNavItemState();
}

class _DesktopNavItemState extends State<_DesktopNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final isHighlighted = widget.isSelected || _hovered;

    final iconColor = isHighlighted
        ? primary
        : (isDark ? Colors.white38 : Colors.black38);
    final icon = Icon(
      widget.icon,
      size: widget.expanded ? 20 : 22,
      color: iconColor,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: widget.expanded ? 14 : 0,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: widget.isSelected
                  ? LinearGradient(
                      colors: [
                        primary.withOpacity(0.2),
                        primary.withOpacity(0.08),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              color: !widget.isSelected && _hovered
                  ? (isDark
                      ? Colors.white.withOpacity(0.06)
                      : Colors.black.withOpacity(0.04))
                  : null,
              border: widget.isSelected
                  ? Border.all(color: primary.withOpacity(0.2))
                  : null,
            ),
            child: widget.expanded
                ? Row(
                    children: [
                      icon,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: widget.isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isHighlighted
                                ? (isDark
                                    ? Colors.white
                                    : Colors.black87)
                                : (isDark
                                    ? Colors.white54
                                    : Colors.black45),
                          ),
                        ),
                      ),
                    ],
                  )
                : Center(child: icon),
          ),
        ),
      ),
    );
  }
}
