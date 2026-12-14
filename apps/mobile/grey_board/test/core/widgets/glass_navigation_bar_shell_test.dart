import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/shell/main_app_shell.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/glass_navigation_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildShellHost({
    required Widget branchBody,
    Size viewportSize = const Size(390, 844),
    EdgeInsets viewInsets = EdgeInsets.zero,
  }) {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainAppShell(
              navigationShell: navigationShell,
              items: const [
                GlassNavigationItem(
                  icon: AppIcons.home,
                  activeIcon: AppIcons.homeFill,
                  label: 'Home',
                ),
                GlassNavigationItem(
                  icon: AppIcons.courses,
                  activeIcon: AppIcons.coursesFill,
                  label: 'Courses',
                ),
              ],
            );
          },
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: '/home', builder: (_, _) => branchBody)],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/courses',
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(size: viewportSize, viewInsets: viewInsets),
      child: MaterialApp.router(
        theme: AppTheme.getThemeData(AppThemeMode.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  group('GlassNavigationBar & MainAppShell dock collapse/expand', () {
    testWidgets(
      'short non-overflowing list ignores 1 downward swipe, collapses on 2 distinct downward swipes, and re-expands on deliberate upward scroll',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildShellHost(
            branchBody: ListView(
              key: const Key('short_vertical_list'),
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120, child: Center(child: Text('Course 1'))),
                SizedBox(height: 120, child: Center(child: Text('Course 2'))),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);

        // 1st downward swipe must NOT collapse.
        final listFinder = find.byKey(const Key('short_vertical_list'));
        await tester.drag(listFinder, const Offset(0, -140));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsNothing);

        // 2nd distinct downward swipe DOES collapse.
        await tester.drag(listFinder, const Offset(0, -140));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsNothing);

        // Deliberate upward drag (>= 40dp) auto-expands the scroll-collapsed dock.
        await tester.drag(listFinder, const Offset(0, 140));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsNothing);
      },
    );

    testWidgets(
      'long scrollable list requires 2 distinct downward swipes at bottom (never collapses on 1) and expands on upward scroll',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = ScrollController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildShellHost(
            branchBody: ListView.builder(
              key: const Key('long_vertical_list'),
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: 15,
              itemBuilder: (_, i) => SizedBox(
                height: 120,
                child: Center(child: Text('Course $i')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();

        final listFinder = find.byKey(const Key('long_vertical_list'));

        // 1st downward swipe at bottom must NOT collapse.
        await tester.drag(listFinder, const Offset(0, -140));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);

        // 2nd downward swipe at bottom collapses the dock.
        await tester.drag(listFinder, const Offset(0, -140));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);

        // Deliberate upward scroll re-expands the dock.
        await tester.drag(listFinder, const Offset(0, 140));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);
      },
    );

    testWidgets(
      'manual collapse via chevron stays collapsed during upward page scroll until tapped or swiped up on collapsed pill',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = ScrollController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildShellHost(
            branchBody: ListView.builder(
              key: const Key('manual_lock_list'),
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: 15,
              itemBuilder: (_, i) =>
                  SizedBox(height: 120, child: Center(child: Text('Item $i'))),
            ),
          ),
        );
        await tester.pumpAndSettle();

        controller.jumpTo(controller.position.maxScrollExtent / 2);
        await tester.pumpAndSettle();

        // Manually collapse via chevron.
        await tester.tap(find.byIcon(AppIcons.chevronDown));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);

        // Deliberate upward scroll on page content MUST keep dock collapsed.
        final listFinder = find.byKey(const Key('manual_lock_list'));
        await tester.drag(listFinder, const Offset(0, 180));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsNothing);

        // Tapping collapsed pill re-expands it cleanly.
        await tester.tap(find.byKey(const ValueKey('collapsed_nav_bar')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);

        // Collapse manually again, verify upward scroll stays locked, then swipe up on pill.
        await tester.tap(find.byIcon(AppIcons.chevronDown));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);

        await tester.drag(listFinder, const Offset(0, 180));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);

        await tester.fling(
          find.byKey(const ValueKey('collapsed_nav_bar')),
          const Offset(0, -80),
          600,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);
      },
    );

    testWidgets(
      'direct vertical drag on GlassNavigationBar ignores casual touch and toggles once on deliberate swipe',
      (tester) async {
        var toggleCount = 0;
        var collapsed = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.getThemeData(AppThemeMode.light),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: Align(
                    alignment: Alignment.bottomCenter,
                    child: GlassNavigationBar(
                      items: const [
                        GlassNavigationItem(
                          icon: AppIcons.home,
                          activeIcon: AppIcons.homeFill,
                          label: 'Home',
                        ),
                        GlassNavigationItem(
                          icon: AppIcons.courses,
                          activeIcon: AppIcons.coursesFill,
                          label: 'Courses',
                        ),
                      ],
                      currentIndex: 0,
                      onItemSelected: (_) {},
                      isCollapsed: collapsed,
                      onToggleCollapse: () {
                        toggleCount++;
                        setState(() => collapsed = !collapsed);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);

        // Small casual 16dp downward drag must NOT accidentally collapse.
        await tester.drag(
          find.byKey(const ValueKey('expanded_nav_bar')),
          const Offset(0, 16),
        );
        await tester.pumpAndSettle();
        expect(toggleCount, equals(0));
        expect(collapsed, isFalse);

        // Deliberate downward fling on expanded dock collapses once.
        await tester.fling(
          find.byKey(const ValueKey('expanded_nav_bar')),
          const Offset(0, 80),
          600,
        );
        await tester.pumpAndSettle();
        expect(toggleCount, equals(1));
        expect(collapsed, isTrue);
        expect(find.byKey(const ValueKey('collapsed_nav_bar')), findsOneWidget);

        // Upward fling on collapsed pill expands once without double-toggling.
        await tester.fling(
          find.byKey(const ValueKey('collapsed_nav_bar')),
          const Offset(0, -80),
          600,
        );
        await tester.pumpAndSettle();
        expect(toggleCount, equals(2));
        expect(collapsed, isFalse);
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);
      },
    );

    testWidgets(
      'horizontal scroll ignores dock collapse and soft-keyboard retreat disables dock pointer interaction',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final horizontalContent = ListView.builder(
          key: const Key('horizontal_list'),
          scrollDirection: Axis.horizontal,
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: 8,
          itemBuilder: (_, i) => SizedBox(width: 120, child: Text('Card $i')),
        );

        await tester.pumpWidget(buildShellHost(branchBody: horizontalContent));
        await tester.pumpAndSettle();

        final hListFinder = find.byKey(const Key('horizontal_list'));
        await tester.drag(hListFinder, const Offset(-180, 0));
        await tester.pumpAndSettle();
        await tester.drag(hListFinder, const Offset(-180, 0));
        await tester.pumpAndSettle();

        // Horizontal scrolling must never collapse the dock.
        expect(find.byKey(const ValueKey('expanded_nav_bar')), findsOneWidget);

        // Soft keyboard retreat hides dock pointer interaction cleanly.
        await tester.pumpWidget(
          buildShellHost(
            branchBody: horizontalContent,
            viewInsets: const EdgeInsets.only(bottom: 300),
          ),
        );
        await tester.pumpAndSettle();

        final ignorePointer = tester.widget<IgnorePointer>(
          find
              .ancestor(
                of: find.byType(GlassNavigationBar),
                matching: find.byType(IgnorePointer),
              )
              .first,
        );
        expect(ignorePointer.ignoring, isTrue);
      },
    );
  });
}
