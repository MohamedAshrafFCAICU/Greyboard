import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_extension.dart';
import '../../l10n/locale_cubit.dart';
import '../../theme/theme.dart';
import '../../theme/theme_cubit.dart';
import '../app_content_card.dart';

/// Card for switching Light <-> OLED, collapsible Signature Palettes, and
/// inline English / Arabic language selection.
class AppearanceCard extends StatefulWidget {
  const AppearanceCard({super.key});

  @override
  State<AppearanceCard> createState() => _AppearanceCardState();
}

class _AppearanceCardState extends State<AppearanceCard> {
  bool _palettesExpanded = false;

  String _signatureName(AppLocalizations l10n, AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.obsidianPlum => l10n.themeObsidianPlum,
      AppThemeMode.warmEspresso => l10n.themeWarmEspresso,
      AppThemeMode.midnightNordic => l10n.themeMidnightNordic,
      AppThemeMode.light || AppThemeMode.dark => l10n.profileExclusive,
    };
  }

  void _togglePalettes() {
    HapticFeedback.lightImpact();
    setState(() => _palettesExpanded = !_palettesExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final segmentedStyle = SegmentedButton.styleFrom(
      selectedBackgroundColor: theme.colorScheme.primary,
      selectedForegroundColor: theme.colorScheme.onPrimary,
      foregroundColor: theme.colorScheme.onSurface,
      textStyle: theme.textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
    );

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.appearance,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.appearanceAndLanguage,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.themeMode,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              BlocBuilder<ThemeCubit, ThemeState>(
                builder: (context, _) {
                  final cubit = context.read<ThemeCubit>();
                  final isSystem = !cubit.hasManualOverride;
                  return TextButton.icon(
                    onPressed: isSystem
                        ? null
                        : () {
                            HapticFeedback.lightImpact();
                            cubit.followSystemTheme();
                          },
                    icon: Icon(
                      isSystem ? AppIcons.check : AppIcons.refresh,
                      size: 14,
                    ),
                    label: Text(l10n.themeSystem),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      textStyle: theme.textTheme.labelSmall,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              return SegmentedButton<AppThemeMode>(
                emptySelectionAllowed: true,
                segments: <ButtonSegment<AppThemeMode>>[
                  ButtonSegment<AppThemeMode>(
                    value: AppThemeMode.light,
                    label: Text(
                      l10n.themeLight,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    icon: const Icon(AppIcons.themeLight),
                  ),
                  ButtonSegment<AppThemeMode>(
                    value: AppThemeMode.dark,
                    label: Text(
                      l10n.themeDarkOled,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    icon: const Icon(AppIcons.themeDarkOled),
                  ),
                ],
                selected: themeState.themeType.isCore
                    ? <AppThemeMode>{themeState.themeType}
                    : <AppThemeMode>{},
                onSelectionChanged: (Set<AppThemeMode> newSelection) {
                  if (newSelection.isNotEmpty) {
                    HapticFeedback.lightImpact();
                    context.read<ThemeCubit>().setTheme(newSelection.first);
                  }
                },
                style: segmentedStyle,
              );
            },
          ),
          const SizedBox(height: 20),
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              final hasActiveSignature = !themeState.themeType.isCore;
              final badgeLabel = hasActiveSignature
                  ? _signatureName(l10n, themeState.themeType)
                  : l10n.profileExclusive;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    button: true,
                    expanded: _palettesExpanded,
                    label: l10n.signaturePalettes,
                    child: InkWell(
                      key: const Key('signature_palettes_header'),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      onTap: _togglePalettes,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    l10n.signaturePalettes,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(
                                            alpha: hasActiveSignature
                                                ? 0.22
                                                : 0.12,
                                          ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      badgeLabel,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 10,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedRotation(
                              turns: _palettesExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                AppIcons.chevronDown,
                                size: 20,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _palettesExpanded
                        ? Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              children: [
                                _SignaturePaletteCard(
                                  mode: AppThemeMode.obsidianPlum,
                                  title: l10n.themeObsidianPlum,
                                  description: l10n.themeObsidianPlumDesc,
                                  icon: AppIcons.themeObsidianPlum,
                                  colorRamp: const [
                                    AppColors.obsidianPlumStep1,
                                    AppColors.obsidianPlumStep2,
                                    AppColors.obsidianPlumStep3,
                                    AppColors.obsidianPlumStep4,
                                    AppColors.obsidianPlumStep5,
                                    AppColors.obsidianPlumStep6,
                                  ],
                                  isSelected:
                                      themeState.themeType ==
                                      AppThemeMode.obsidianPlum,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    context.read<ThemeCubit>().setTheme(
                                      AppThemeMode.obsidianPlum,
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                _SignaturePaletteCard(
                                  mode: AppThemeMode.warmEspresso,
                                  title: l10n.themeWarmEspresso,
                                  description: l10n.themeWarmEspressoDesc,
                                  icon: AppIcons.themeWarmEspresso,
                                  colorRamp: const [
                                    AppColors.warmEspressoStep1,
                                    AppColors.warmEspressoStep2,
                                    AppColors.warmEspressoStep3,
                                    AppColors.warmEspressoStep4,
                                    AppColors.warmEspressoStep5,
                                    AppColors.warmEspressoStep6,
                                  ],
                                  isSelected:
                                      themeState.themeType ==
                                      AppThemeMode.warmEspresso,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    context.read<ThemeCubit>().setTheme(
                                      AppThemeMode.warmEspresso,
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                _SignaturePaletteCard(
                                  mode: AppThemeMode.midnightNordic,
                                  title: l10n.themeMidnightNordic,
                                  description: l10n.themeMidnightNordicDesc,
                                  icon: AppIcons.themeMidnightNordic,
                                  colorRamp: const [
                                    AppColors.midnightNordicStep1,
                                    AppColors.midnightNordicStep2,
                                    AppColors.midnightNordicStep3,
                                    AppColors.midnightNordicStep4,
                                    AppColors.midnightNordicStep5,
                                    AppColors.midnightNordicStep6,
                                  ],
                                  isSelected:
                                      themeState.themeType ==
                                      AppThemeMode.midnightNordic,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    context.read<ThemeCubit>().setTheme(
                                      AppThemeMode.midnightNordic,
                                    );
                                  },
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            l10n.language,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          BlocBuilder<LanguageCubit, Locale>(
            builder: (context, locale) {
              final currentLang = AppLanguage.fromCode(locale.languageCode);
              return SegmentedButton<AppLanguage>(
                key: const Key('language_segmented_button'),
                segments: <ButtonSegment<AppLanguage>>[
                  ButtonSegment<AppLanguage>(
                    value: AppLanguage.english,
                    label: Text(
                      AppLanguage.english.nativeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<AppLanguage>(
                    value: AppLanguage.arabic,
                    label: Text(
                      AppLanguage.arabic.nativeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: <AppLanguage>{currentLang},
                onSelectionChanged: (Set<AppLanguage> newSelection) {
                  if (newSelection.isNotEmpty) {
                    final selected = newSelection.first;
                    if (selected != currentLang) {
                      HapticFeedback.lightImpact();
                      context.read<LocaleCubit>().setLanguage(selected.code);
                    }
                  }
                },
                style: segmentedStyle,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SignaturePaletteCard extends StatelessWidget {
  final AppThemeMode mode;
  final String title;
  final String description;
  final IconData icon;
  final List<Color> colorRamp;
  final bool isSelected;
  final VoidCallback onTap;

  const _SignaturePaletteCard({
    required this.mode,
    required this.title,
    required this.description,
    required this.icon,
    required this.colorRamp,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: isSelected
          ? theme.colorScheme.primary.withValues(alpha: 0.08)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: isSelected ? 2.0 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.5,
                              ),
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? Icon(
                            AppIcons.check,
                            size: 14,
                            color: theme.colorScheme.onPrimary,
                          )
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 14,
                  child: Row(
                    children: colorRamp
                        .map(
                          (color) => Expanded(child: Container(color: color)),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
