import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/theme.dart';

class ProfileDesktopLayout extends StatelessWidget {
  final Widget identityCard;
  final Widget personalInfoCard;
  final Widget securityCard;
  final Widget preferencesSection;

  const ProfileDesktopLayout({
    super.key,
    required this.identityCard,
    required this.personalInfoCard,
    required this.securityCard,
    required this.preferencesSection,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppLayout.bottomShellClearance(context),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identityCard,
                    const SizedBox(height: AppSpacing.md),
                    securityCard,
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    personalInfoCard,
                    const SizedBox(height: AppSpacing.md),
                    preferencesSection,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
