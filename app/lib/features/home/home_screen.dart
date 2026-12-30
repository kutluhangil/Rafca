import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_mode_controller.dart';
import '../../design/components/liquid_glass.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/typography.dart';
import '../../l10n/app_localizations.dart';
import '../library/screens/library_screen.dart';
import '../library/screens/shelves_screen.dart';

/// Root home screen hosting Library and Shelves with an iOS 26 Liquid Glass
/// floating tab dock and detached circular camera scanner control.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(themeModeControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.spineColors;

    return Scaffold(
      backgroundColor: scheme.surface,
      extendBody: true,
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: SpineSpacing.pageMargin,
        title: Text(
          l10n?.appName ?? 'Rafça',
          style: SpineTypography.headlineMedium.copyWith(
            color: scheme.onSurface,
            fontSize: 28,
          ),
        ),
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          LiquidGlassIconButton(
            size: 40,
            iconSize: 19,
            onPressed: () =>
                ref.read(themeModeControllerProvider.notifier).cycle(),
            icon: switch (mode) {
              ThemeMode.system => Icons.brightness_auto_outlined,
              ThemeMode.dark => Icons.dark_mode_outlined,
              ThemeMode.light => Icons.light_mode_outlined,
            },
            tooltip: '${l10n?.themeLabel ?? 'Tema'}: ${switch (mode) {
              ThemeMode.system => l10n?.themeSystem ?? 'Sistem',
              ThemeMode.dark => l10n?.themeDark ?? 'Koyu',
              ThemeMode.light => l10n?.themeLight ?? 'Açık',
            }}',
          ),
          const SizedBox(width: SpineSpacing.sm),
          LiquidGlassIconButton(
            size: 40,
            iconSize: 19,
            onPressed: () => context.push(Routes.settings),
            icon: Icons.settings_outlined,
            tooltip: l10n?.settings ?? 'Settings',
          ),
          if (kDebugMode) ...[
            const SizedBox(width: SpineSpacing.sm),
            LiquidGlassIconButton(
              size: 40,
              iconSize: 19,
              onPressed: () => context.push(Routes.gallery),
              icon: Icons.palette_outlined,
              tooltip: l10n?.designGallery ?? 'Design Gallery',
            ),
          ],
          const SizedBox(width: SpineSpacing.pageMargin),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          LibraryScreen(),
          ShelvesScreen(embedded: true),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          SpineSpacing.lg,
          0,
          SpineSpacing.lg,
          SpineSpacing.md,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: LiquidGlassSurface(
                borderRadius: BorderRadius.circular(32),
                padding: const EdgeInsets.all(5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DockTabItem(
                      icon: _tabIndex == 0
                          ? Icons.library_books_rounded
                          : Icons.library_books_outlined,
                      label: l10n?.libraryTab ?? 'Kütüphane',
                      isActive: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                    const SizedBox(width: 4),
                    _DockTabItem(
                      icon: _tabIndex == 1
                          ? Icons.shelves
                          : Icons.shelves,
                      label: l10n?.shelvesTab ?? 'Raflar',
                      isActive: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: SpineSpacing.md),
            // Detached circular iOS 26 Liquid Glass camera action
            Semantics(
              button: true,
              label: l10n?.scanShelf ?? 'Raf Tara',
              child: Tooltip(
                message: l10n?.scanShelf ?? 'Raf Tara',
                child: ApplePressScale(
                  pressedScale: 0.92,
                  onTap: () => context.push(Routes.capture),
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: semantic.brass,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: semantic.brass.withValues(alpha: 0.34),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.photo_camera_rounded,
                      color: semantic.onBrass,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockTabItem extends StatelessWidget {
  const _DockTabItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final scheme = Theme.of(context).colorScheme;
    final color = isActive ? semantic.brass : scheme.onSurface;

    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: ApplePressScale(
        pressedScale: 0.94,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? semantic.brass.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                style: SpineTypography.bodySmall.copyWith(
                  color: color,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
