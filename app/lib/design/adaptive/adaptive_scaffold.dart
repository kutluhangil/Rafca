import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'adaptive_platform.dart';

/// A page shell that follows each platform's navigation conventions.
///
/// SPINE_BLUEPRINT.md 4.6:
/// * Android — large collapsing app bar, Material navigation bar.
/// * iOS — large title that collapses to inline on scroll, Cupertino tab bar.
///
/// Feature code calls this and never branches on the platform itself.
class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.leading,
    this.bottomBar,
    this.floatingAction,
    this.largeTitle = true,
    this.scrollable = true,
  });

  /// Shown in the app bar or navigation bar.
  final String title;

  /// Page content. When [scrollable] is true, wrapped inside a scroll view;
  /// when false, receives bounded viewport constraints below the bar.
  final Widget body;

  final List<Widget> actions;
  final Widget? leading;
  final Widget? bottomBar;
  final Widget? floatingAction;

  /// Whether the title starts large and collapses on scroll.
  final bool largeTitle;

  /// Whether the scaffold wraps [body] in a scrollable sliver list.
  /// Set to false for screens whose body manages its own bounded layout
  /// (e.g. crop editor, processing overlay).
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return switch (AdaptivePlatform.current) {
      AdaptivePlatform.material => _buildMaterial(context),
      AdaptivePlatform.cupertino => _buildCupertino(context),
    };
  }

  Widget _buildMaterial(BuildContext context) {
    final theme = Theme.of(context);
    if (!scrollable) {
      return Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: leading,
          actions: actions,
          backgroundColor: theme.colorScheme.surface,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SpineSpacing.pageMargin,
            ),
            child: body,
          ),
        ),
        bottomNavigationBar: bottomBar,
        floatingActionButton: floatingAction,
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(title),
            leading: leading,
            actions: actions,
            expandedHeight: largeTitle ? null : kToolbarHeight,
            backgroundColor: theme.colorScheme.surface,
            surfaceTintColor: Colors.transparent,
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: SpineSpacing.pageMargin,
            ),
            sliver: SliverToBoxAdapter(child: body),
          ),
        ],
      ),
      bottomNavigationBar: bottomBar,
      floatingActionButton: floatingAction,
    );
  }

  Widget _buildCupertino(BuildContext context) {
    final theme = Theme.of(context);
    final wrappedLeading = leading == null
        ? null
        : Material(type: MaterialType.transparency, child: leading);
    final wrappedTrailing = actions.isEmpty
        ? null
        : Material(
            type: MaterialType.transparency,
            child: Row(mainAxisSize: MainAxisSize.min, children: actions),
          );
    final navBorder = Border(
      bottom: BorderSide(
        color: theme.colorScheme.outlineVariant,
        width: SpineBorders.hairline,
      ),
    );

    if (!scrollable) {
      return CupertinoPageScaffold(
        backgroundColor: theme.colorScheme.surface,
        navigationBar: CupertinoNavigationBar(
          middle: Text(
            title,
            style: SpineTypography.headlineSmall.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          leading: wrappedLeading,
          trailing: wrappedTrailing,
          backgroundColor: theme.colorScheme.surface,
          border: navBorder,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SpineSpacing.pageMargin,
              ),
              child: body,
            ),
          ),
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: theme.colorScheme.surface,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                CupertinoSliverNavigationBar(
                  largeTitle: Text(
                    title,
                    style: SpineTypography.headlineMedium.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  leading: wrappedLeading,
                  trailing: wrappedTrailing,
                  backgroundColor: theme.colorScheme.surface,
                  border: navBorder,
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpineSpacing.pageMargin,
                  ),
                  sliver: SliverToBoxAdapter(child: body),
                ),
              ],
            ),
            if (bottomBar != null)
              Align(alignment: Alignment.bottomCenter, child: bottomBar!),
          ],
        ),
      ),
    );
  }
}
