import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../layout_manager/app_layout.dart';
import '../../theme/app_spacing.dart';
import '../app_content_card.dart';
import '../skeleton_loader.dart';

enum _CalendarSkeletonMode { sliver, mobile, tablet, desktop }

/// Component-matched monochrome calendar skeleton ported from GraphSphere
/// using [LayoutBuilder] (zero `MediaQuery.sizeOf`) and Greyboard Light/OLED
/// [SkeletonLoader] tokens.
class AppCalendarSkeleton extends StatelessWidget {
  final _CalendarSkeletonMode _mode;

  const AppCalendarSkeleton.sliver({super.key})
    : _mode = _CalendarSkeletonMode.sliver;

  const AppCalendarSkeleton.mobile({super.key})
    : _mode = _CalendarSkeletonMode.mobile;

  const AppCalendarSkeleton.tablet({super.key})
    : _mode = _CalendarSkeletonMode.tablet;

  const AppCalendarSkeleton.desktop({super.key})
    : _mode = _CalendarSkeletonMode.desktop;

  @override
  Widget build(BuildContext context) {
    final gridCard = _CalendarGridSkeletonCard();
    final agendaCards = _AgendaCardsSkeleton();

    if (_mode == _CalendarSkeletonMode.sliver) {
      return LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 900) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: gridCard),
                const SizedBox(width: AppSpacing.lg),
                Expanded(flex: 5, child: agendaCards),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              gridCard,
              const SizedBox(height: AppSpacing.md),
              agendaCards,
            ],
          );
        },
      );
    }

    if (_mode == _CalendarSkeletonMode.desktop) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppLayout.bottomShellClearance(context),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: gridCard),
                const SizedBox(width: AppSpacing.lg),
                Expanded(flex: 5, child: agendaCards),
              ],
            ),
          ),
        ),
      );
    }

    final isTablet = _mode == _CalendarSkeletonMode.tablet;
    final horizontal = isTablet ? AppSpacing.lg : AppSpacing.md;
    final bottomClearance = AppLayout.bottomShellClearance(context);
    final minHeight = isTablet ? 620.0 : 600.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final targetHeight = constraints.maxHeight.isFinite
            ? math.max(constraints.maxHeight, minHeight)
            : minHeight;
        final content = SizedBox(
          height: targetHeight,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isTablet ? 880 : double.infinity,
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  horizontal,
                  AppSpacing.xs,
                  horizontal,
                  bottomClearance,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SkeletonLoader(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBone(
                            width: 104,
                            height: 36,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                          ),
                          SkeletonBone(
                            width: 44,
                            height: 44,
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isTablet ? AppSpacing.md : AppSpacing.sm),
                    Expanded(
                      child: _FullScreenGridSkeletonCard(isTablet: isTablet),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: content,
        );
      },
    );
  }
}

class _FullScreenGridSkeletonCard extends StatelessWidget {
  final bool isTablet;

  const _FullScreenGridSkeletonCard({required this.isTablet});

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      padding: EdgeInsets.all(isTablet ? AppSpacing.md : AppSpacing.sm + 2),
      child: SkeletonLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBone(width: 112, height: 22),
                Row(
                  children: [
                    SkeletonBone(width: 28, height: 28),
                    SizedBox(width: 6),
                    SkeletonBone(
                      width: 54,
                      height: 28,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                    SizedBox(width: 6),
                    SkeletonBone(width: 28, height: 28),
                    SizedBox(width: 6),
                    SkeletonBone(width: 28, height: 28),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(
                7,
                (_) => const SkeletonBone(width: 24, height: 12),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: Column(
                children: List.generate(
                  6,
                  (weekIdx) => Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(7, (dayIdx) {
                        final hasPill = (weekIdx + dayIdx) % 4 == 1;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(2.0),
                            child: Column(
                              children: [
                                const SizedBox(height: 4),
                                const SkeletonBone(width: 18, height: 11),
                                if (hasPill) ...[
                                  const SizedBox(height: 6),
                                  const SkeletonBone(
                                    width: double.infinity,
                                    height: 9,
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(3),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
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

class _CalendarGridSkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SkeletonLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBone(width: 120, height: 22),
                Row(
                  children: [
                    SkeletonBone(width: 28, height: 28),
                    SizedBox(width: 8),
                    SkeletonBone(width: 56, height: 28),
                    SizedBox(width: 8),
                    SkeletonBone(width: 28, height: 28),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(
                7,
                (_) => const SkeletonBone(width: 24, height: 12),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...List.generate(
              5,
              (_) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(
                    7,
                    (_) => const SkeletonBone(
                      width: 28,
                      height: 28,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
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

class _AgendaCardsSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        return Column(
          children: List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppContentCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: SkeletonLoader(
                  child: Row(
                    children: [
                      const SkeletonBone(width: 4, height: 40),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBone(
                              width: available * (index.isEven ? 0.55 : 0.40),
                              height: 16,
                            ),
                            const SizedBox(height: 8),
                            SkeletonBone(width: available * 0.30, height: 12),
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
      },
    );
  }
}
