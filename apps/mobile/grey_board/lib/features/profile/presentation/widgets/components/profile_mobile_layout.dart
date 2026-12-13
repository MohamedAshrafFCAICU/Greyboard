import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/theme.dart';

class ProfileMobileLayout extends StatelessWidget {
  final Widget identityCard;
  final Widget personalInfoCard;
  final Widget securityCard;
  final Widget preferencesSection;

  const ProfileMobileLayout({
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
        AppSpacing.sm,
        AppSpacing.lg,
        AppLayout.bottomShellClearance(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          identityCard,
          const SizedBox(height: AppSpacing.md),
          personalInfoCard,
          const SizedBox(height: AppSpacing.md),
          securityCard,
          const SizedBox(height: AppSpacing.md),
          preferencesSection,
        ],
      ),
    );
  }
}
