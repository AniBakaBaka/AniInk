import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/glass_widgets.dart';
import '../../core/storage/local_storage.dart';
import '../../providers/source_provider.dart';
import '../../providers/reader_provider.dart';
import '../shell/shell_page.dart' show isDesktopPlatform;

const _themeModeLabels = {
  ThemeMode.system: '跟随系统',
  ThemeMode.light: '浅色',
  ThemeMode.dark: '深色',
};

final themeProvider = StateProvider<ThemeMode>((ref) {
  final saved = LocalStorage.getSetting<String>('theme_mode');
  switch (saved) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
});

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeProvider);
    final readerMode = ref.watch(readerModeProvider);
    final sources = ref.watch(allSourcesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: PageBackground(
        orbs: [
          BackgroundOrb(
            color: const Color(0xFF636EF6),
            position: const Alignment(-0.5, -0.7),
            size: 220,
          ),
          BackgroundOrb(
            color: const Color(0xFF8D95F8),
            position: const Alignment(0.6, 0.6),
            size: 200,
          ),
        ],
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PageTitle(title: '设置'),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                          16, 4, 16, isDesktopPlatform ? 24 : 100),
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: SectionHeader(title: '外观'),
                        ),
                        GlassCard(
                          child: Column(
                            children: [
                              _SettingsTile(
                                icon: Icons.palette_outlined,
                                title: '主题模式',
                                subtitle: _themeModeLabels[themeMode]!,
                                onTap: () =>
                                    _showThemePicker(context, ref, themeMode),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: SectionHeader(title: '阅读'),
                        ),
                        GlassCard(
                          child: Column(
                            children: [
                              _SettingsTile(
                                icon: Icons.chrome_reader_mode_outlined,
                                title: '阅读模式',
                                subtitle: readerMode == ReaderMode.vertical
                                    ? '上下滚动'
                                    : '左右翻页',
                                onTap: () {
                                  final next =
                                      readerMode == ReaderMode.vertical
                                          ? ReaderMode.horizontal
                                          : ReaderMode.vertical;
                                  ref.read(readerModeProvider.notifier).state =
                                      next;
                                  LocalStorage.setSetting(
                                      'reader_mode', next.name);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: SectionHeader(title: '漫画源'),
                        ),
                        GlassCard(
                          child: Column(
                            children: sources.asMap().entries.map((entry) {
                              final source = entry.value;
                              final isLast =
                                  entry.key == sources.length - 1;
                              return Column(
                                children: [
                                  _SettingsTile(
                                    icon: Icons.menu_book_rounded,
                                    title: source.name,
                                    subtitle: source.baseUrl,
                                    trailing: GlassChip(
                                      label: source.language.toUpperCase(),
                                    ),
                                  ),
                                  if (!isLast)
                                    Divider(
                                      height: 1,
                                      color: isDark
                                          ? Colors.white.withOpacity(0.06)
                                          : Colors.black.withOpacity(0.04),
                                    ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: SectionHeader(title: '关于'),
                        ),
                        GlassCard(
                          child: Column(
                            children: [
                              _SettingsTile(
                                icon: Icons.auto_awesome_outlined,
                                title: 'AniInk',
                                subtitle: 'v1.0.0 · 多源漫画阅读器',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showThemePicker(
      BuildContext context, WidgetRef ref, ThemeMode current) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF181B22).withOpacity(0.95)
                  : Colors.white.withOpacity(0.95),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text('选择主题',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                ...[
                  (ThemeMode.system, '跟随系统', Icons.brightness_auto_rounded),
                  (ThemeMode.light, '浅色', Icons.light_mode_rounded),
                  (ThemeMode.dark, '深色', Icons.dark_mode_rounded),
                ].map((item) {
                  final isSelected = current == item.$1;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: ListTile(
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: isSelected
                              ? const Color(0xFF636EF6).withOpacity(0.15)
                              : (isDark
                                  ? Colors.white.withOpacity(0.06)
                                  : Colors.black.withOpacity(0.04)),
                        ),
                        child: Icon(item.$3,
                            size: 18,
                            color: isSelected
                                ? const Color(0xFF636EF6)
                                : (isDark
                                    ? Colors.white38
                                    : Colors.black38)),
                      ),
                      title: Text(item.$2,
                          style:
                              const TextStyle(fontWeight: FontWeight.w500)),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF636EF6), size: 20)
                          : null,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      selected: isSelected,
                      selectedTileColor:
                          const Color(0xFF636EF6).withOpacity(0.08),
                      onTap: () {
                        ref.read(themeProvider.notifier).state = item.$1;
                        LocalStorage.setSetting(
                            'theme_mode', item.$1.name);
                        Navigator.pop(ctx);
                      },
                    ),
                  );
                }),
                SizedBox(
                    height: MediaQuery.of(context).padding.bottom + 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _SettingsTile({
    required this.icon,
    this.iconColor = const Color(0xFF636EF6),
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: iconColor.withOpacity(isDark ? 0.15 : 0.1),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white38 : Colors.black26,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right_rounded,
                  size: 20,
                  color: isDark ? Colors.white24 : Colors.black26),
          ],
        ),
      ),
    );
  }
}
