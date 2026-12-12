import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_extension.dart';
import '../../l10n/locale_cubit.dart';
import '../../theme/theme.dart';
import '../../theme/theme_cubit.dart';
import '../app_content_card.dart';
import '../language_selection_sheet.dart';

class AppearanceCard extends StatelessWidget {
  const AppearanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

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
                  '${l10n.appearance} & ${l10n.language}',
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
                        : () => cubit.followSystemTheme(),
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
                    label: Text(l10n.themeLight),
                    icon: const Icon(AppIcons.themeLight),
                  ),
                  ButtonSegment<AppThemeMode>(
                    value: AppThemeMode.dark,
                    label: Text(l10n.themeDarkOled),
                    icon: const Icon(AppIcons.themeDarkOled),
                  ),
                ],
                selected: themeState.themeType.isCore
                    ? <AppThemeMode>{themeState.themeType}
                    : <AppThemeMode>{},
                onSelectionChanged: (Set<AppThemeMode> newSelection) {
                  if (newSelection.isNotEmpty) {
                    context.read<ThemeCubit>().setTheme(newSelection.first);
                  }
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: theme.colorScheme.primary,
                  selectedForegroundColor: theme.colorScheme.onPrimary,
                  foregroundColor: theme.colorScheme.onSurface,
                  textStyle: theme.textTheme.bodySmall,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                l10n.signaturePalettes,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.profileExclusive,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              return Column(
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
                        themeState.themeType == AppThemeMode.obsidianPlum,
                    onTap: () => context.read<ThemeCubit>().setTheme(
                      AppThemeMode.obsidianPlum,
                    ),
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
                        themeState.themeType == AppThemeMode.warmEspresso,
                    onTap: () => context.read<ThemeCubit>().setTheme(
                      AppThemeMode.warmEspresso,
                    ),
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
                        themeState.themeType == AppThemeMode.midnightNordic,
                    onTap: () => context.read<ThemeCubit>().setTheme(
                      AppThemeMode.midnightNordic,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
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
              return Material(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.35,
                ),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => LanguageSelectionSheet.show(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 12.0,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.language,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentLang.nativeName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (currentLang.nativeName !=
                                  currentLang.englishName)
                                Text(
                                  currentLang.englishName,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          AppIcons.chevronRight,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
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
                            Icons.check,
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
