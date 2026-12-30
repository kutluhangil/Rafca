import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_mode_controller.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/typography.dart';
import '../../l10n/app_localizations.dart';
import '../library/screens/library_screen.dart';
import '../library/screens/shelves_screen.dart';

/// The root home screen hosting the Library and Shelves views.
///
/// Implements SPINE_BLUEPRINT.md §8 (FAZ 8) and Nocturnal Archivist navigation.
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
      appBar: AppBar(
        title: Text(
          l10n?.appName ?? 'Rafça',
          style: SpineTypography.headlineMedium.copyWith(
            color: semantic.brass,
          ),
        ),
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () =>
                ref.read(themeModeControllerProvider.notifier).cycle(),
            icon: Icon(switch (mode) {
              ThemeMode.system => Icons.brightness_auto_outlined,
              ThemeMode.dark => Icons.dark_mode_outlined,
              ThemeMode.light => Icons.light_mode_outlined,
            }),
            tooltip: '${l10n?.themeLabel ?? 'Tema'}: ${switch (mode) {
              ThemeMode.system => l10n?.themeSystem ?? 'Sistem',
              ThemeMode.dark => l10n?.themeDark ?? 'Koyu',
              ThemeMode.light => l10n?.themeLight ?? 'Açık',
            }}',
          ),
          IconButton(
            onPressed: () => context.push(Routes.settings),
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n?.settings ?? 'Settings',
          ),
          if (kDebugMode)
            IconButton(
              onPressed: () => context.push(Routes.gallery),
              icon: const Icon(Icons.palette_outlined),
              tooltip: l10n?.designGallery ?? 'Design Gallery',
            ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          LibraryScreen(),
          ShelvesScreen(embedded: true),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border(
            top: BorderSide(
              color: semantic.hairline,
              width: SpineBorders.hairline,
            ),
          ),
        ),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                _NavBarItem(
                  icon: Icons.library_books,
                  label: l10n?.libraryTab ?? 'Kütüphane',
                  isActive: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                // Center Scan Action
                Semantics(
                  button: true,
                  label: l10n?.scanShelf ?? 'Raf Tara',
                  child: Tooltip(
                    message: l10n?.scanShelf ?? 'Raf Tara',
                    child: Material(
                      color: semantic.brass,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => context.push(Routes.capture),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: semantic.topEdgeGlow,
                              width: SpineBorders.hairline,
                            ),
                          ),
                          child: Icon(
                            Icons.photo_camera,
                            color: semantic.onBrass,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _NavBarItem(
                  icon: Icons.shelves,
                  label: l10n?.shelvesTab ?? 'Raflar',
                  isActive: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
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

    final color = isActive ? semantic.brass : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 2),
              Text(
                label,
                style: SpineTypography.metadataCaps.copyWith(
                  color: color,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
