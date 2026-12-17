import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_enums.dart';
import '../utils/course_ui_helper.dart';

/// Shared Step 2 form fields for both `CreateCourseSheet` and
/// `CourseSettingsSheet` covering enrollment capacity, policies, visibility,
/// and student-ID / waitlist toggles.
class CourseFormStep2Fields extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String keyPrefix;
  final TextEditingController maxStudentsController;
  final TextEditingController domainController;
  final TextEditingController coursePolicyController;
  final TextEditingController gradingPolicyController;
  final CourseVisibility visibility;
  final bool autoStudentId;
  final bool allowWaitlist;
  final bool allowDownloads;
  final bool restrictToSingleDevice;
  final bool isSubmitting;
  final bool isSubmitEnabled;
  final String submitLabel;
  final String loadingLabel;
  final String? Function(String field) firstFieldError;
  final ValueChanged<CourseVisibility> onVisibilityChanged;
  final ValueChanged<bool> onAutoStudentIdChanged;
  final ValueChanged<bool> onAllowWaitlistChanged;
  final ValueChanged<bool>? onAllowDownloadsChanged;
  final ValueChanged<bool>? onRestrictToSingleDeviceChanged;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  const CourseFormStep2Fields({
    super.key,
    required this.formKey,
    this.keyPrefix = 'create_course',
    required this.maxStudentsController,
    required this.domainController,
    required this.coursePolicyController,
    required this.gradingPolicyController,
    required this.visibility,
    required this.autoStudentId,
    required this.allowWaitlist,
    this.allowDownloads = false,
    this.restrictToSingleDevice = false,
    required this.isSubmitting,
    this.isSubmitEnabled = true,
    required this.submitLabel,
    required this.loadingLabel,
    required this.firstFieldError,
    required this.onVisibilityChanged,
    required this.onAutoStudentIdChanged,
    required this.onAllowWaitlistChanged,
    this.onAllowDownloadsChanged,
    this.onRestrictToSingleDeviceChanged,
    required this.onBack,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppNumberField(
            key: Key('${keyPrefix}_max_students_field'),
            controller: maxStudentsController,
            label: l10n.maxStudentsLabel,
            hint: l10n.maxStudentsHint,
            allowDecimal: false,
            allowNegative: false,
            isRequired: false,
            min: 1,
            max: 2147483647,
            padding: EdgeInsets.zero,
            minErrorMessage: l10n.validationMaxStudentsPositive,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: Key('${keyPrefix}_domain_field'),
            controller: domainController,
            label: l10n.specifiedDomainLabel,
            hintText: l10n.specifiedDomainHint,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            errorText: firstFieldError('specifiedDomain'),
            validator: (val) {
              if (!CourseUiHelper.isValidDomain(val ?? '')) {
                return l10n.validationDomainInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: Key('${keyPrefix}_policy_field'),
            controller: coursePolicyController,
            label: l10n.coursePolicyLabel,
            hintText: l10n.coursePolicyHint,
            minLines: 2,
            maxLines: 4,
            errorText: firstFieldError('coursePolicy'),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: Key('${keyPrefix}_grading_policy_field'),
            controller: gradingPolicyController,
            label: l10n.gradingPolicyLabel,
            hintText: l10n.gradingPolicyHint,
            minLines: 2,
            maxLines: 4,
            errorText: firstFieldError('gradingPolicy'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.courseVisibilityLabel,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSegmentedTabs<CourseVisibility>(
            activeValue: visibility,
            onChanged: onVisibilityChanged,
            items: [
              AppSegmentedTabItem(
                buttonKey: Key('${keyPrefix}_visibility_private'),
                value: CourseVisibility.private,
                label: l10n.visibilityPrivate,
                icon: AppIcons.visibilityPrivate,
              ),
              AppSegmentedTabItem(
                buttonKey: Key('${keyPrefix}_visibility_public'),
                value: CourseVisibility.public,
                label: l10n.visibilityPublic,
                icon: AppIcons.visibilityPublic,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppContentCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  key: Key('${keyPrefix}_auto_student_id_switch'),
                  value: autoStudentId,
                  onChanged: isSubmitting ? null : onAutoStudentIdChanged,
                  title: Text(
                    l10n.autoStudentIdLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.autoStudentIdSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  key: Key('${keyPrefix}_allow_waitlist_switch'),
                  value: allowWaitlist,
                  onChanged: isSubmitting ? null : onAllowWaitlistChanged,
                  title: Text(
                    l10n.allowWaitlistLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.allowWaitlistSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  key: Key('${keyPrefix}_allow_downloads_switch'),
                  value: allowDownloads,
                  onChanged: (isSubmitting || onAllowDownloadsChanged == null)
                      ? null
                      : onAllowDownloadsChanged,
                  title: Text(
                    l10n.allowDownloadsLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.allowDownloadsSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  key: Key('${keyPrefix}_single_device_lock_switch'),
                  value: restrictToSingleDevice,
                  onChanged:
                      (isSubmitting || onRestrictToSingleDeviceChanged == null)
                      ? null
                      : onRestrictToSingleDeviceChanged,
                  title: Text(
                    l10n.restrictToSingleDeviceLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.restrictToSingleDeviceSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              AppActionButton(
                key: Key('${keyPrefix}_back_step_button'),
                label: l10n.backStepAction,
                variant: AppButtonVariant.outline,
                isFullWidth: false,
                onPressed: isSubmitting ? null : onBack,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppActionButton(
                  key: Key('${keyPrefix}_submit_button'),
                  label: submitLabel,
                  loadingLabel: loadingLabel,
                  isLoading: isSubmitting,
                  onPressed: (isSubmitting || !isSubmitEnabled)
                      ? null
                      : onSubmit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
