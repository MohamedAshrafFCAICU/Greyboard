import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/theme.dart';
import '../theme/theme_cubit.dart';

/// 2-way AppBar theme toggle icon button (Light <-> OLED).
/// Signature palettes are exclusive to Settings ([AppearanceCard]).
class SwapThemeIcon extends StatelessWidget {
  const SwapThemeIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ThemeCubit? themeCubit;
    try {
      themeCubit = BlocProvider.of<ThemeCubit>(context);
    } catch (_) {
      themeCubit = null;
    }

    if (themeCubit == null) {
      final isDark = theme.brightness == Brightness.dark;
      return IconButton(
        icon: Icon(
          isDark ? AppIcons.themeDarkOled : AppIcons.themeLight,
          color: theme.colorScheme.onSurface,
          size: 20,
        ),
        tooltip: context.l10n.themeLightTooltip,
        onPressed: null,
      );
    }

    return BlocBuilder<ThemeCubit, ThemeState>(
      bloc: themeCubit,
      builder: (context, state) {
        final icon = switch (state.themeType) {
          AppThemeMode.light => AppIcons.themeLight,
          AppThemeMode.dark ||
          AppThemeMode.obsidianPlum ||
          AppThemeMode.warmEspresso ||
          AppThemeMode.midnightNordic => AppIcons.themeDarkOled,
        };
        final tooltip = switch (state.themeType) {
          AppThemeMode.light => context.l10n.themeDarkOledTooltip,
          _ => context.l10n.themeLightTooltip,
        };

        return IconButton(
          icon: Icon(icon, color: theme.colorScheme.onSurface, size: 20),
          tooltip: tooltip,
          onPressed: () {
            HapticFeedback.lightImpact();
            themeCubit?.toggleLightOled();
          },
        );
      },
    );
  }
}
