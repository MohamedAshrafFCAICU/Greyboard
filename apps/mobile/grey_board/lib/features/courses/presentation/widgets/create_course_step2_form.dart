import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_enums.dart';
import '../bloc/create_course_state.dart';
import '../utils/course_ui_helper.dart';

/// Step 2 form inside [CreateCourseSheet] covering enrollment capacity,
/// policies, visibility, and student-ID / waitlist toggles.
class CreateCourseStep2Form extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController maxStudentsController;
  final TextEditingController domainController;
  final TextEditingController coursePolicyController;
  final TextEditingController gradingPolicyController;
  final CourseVisibility visibility;
  final bool autoStudentId;
  final bool allowWaitlist;
  final CreateCourseState state;
  final ValueChanged<CourseVisibility> onVisibilityChanged;
  final ValueChanged<bool> onAutoStudentIdChanged;
  final ValueChanged<bool> onAllowWaitlistChanged;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  const CreateCourseStep2Form({
    super.key,
    required this.formKey,
    required this.maxStudentsController,
    required this.domainController,
    required this.coursePolicyController,
    required this.gradingPolicyController,
    required this.visibility,
    required this.autoStudentId,
    required this.allowWaitlist,
    required this.state,
    required this.onVisibilityChanged,
    required this.onAutoStudentIdChanged,
    required this.onAllowWaitlistChanged,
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
            key: const Key('create_course_max_students_field'),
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
            key: const Key('create_course_domain_field'),
            controller: domainController,
            label: l10n.specifiedDomainLabel,
            hintText: l10n.specifiedDomainHint,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            errorText: state.firstFieldError('specifiedDomain'),
            validator: (val) {
              if (!CourseUiHelper.isValidDomain(val ?? '')) {
                return l10n.validationDomainInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_policy_field'),
            controller: coursePolicyController,
            label: l10n.coursePolicyLabel,
            hintText: l10n.coursePolicyHint,
            minLines: 2,
            maxLines: 4,
            errorText: state.firstFieldError('coursePolicy'),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_grading_policy_field'),
            controller: gradingPolicyController,
            label: l10n.gradingPolicyLabel,
            hintText: l10n.gradingPolicyHint,
            minLines: 2,
            maxLines: 4,
            errorText: state.firstFieldError('gradingPolicy'),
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
                buttonKey: const Key('create_course_visibility_private'),
                value: CourseVisibility.private,
                label: l10n.visibilityPrivate,
                icon: AppIcons.visibilityPrivate,
              ),
              AppSegmentedTabItem(
                buttonKey: const Key('create_course_visibility_public'),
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
                  key: const Key('create_course_auto_student_id_switch'),
                  value: autoStudentId,
                  onChanged: state.isSubmitting ? null : onAutoStudentIdChanged,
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
                  key: const Key('create_course_allow_waitlist_switch'),
                  value: allowWaitlist,
                  onChanged: state.isSubmitting ? null : onAllowWaitlistChanged,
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
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              AppActionButton(
                key: const Key('create_course_back_step_button'),
                label: l10n.backStepAction,
                variant: AppButtonVariant.outline,
                isFullWidth: false,
                onPressed: state.isSubmitting ? null : onBack,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppActionButton(
                  key: const Key('create_course_submit_button'),
                  label: l10n.createCourseAction,
                  loadingLabel: l10n.creatingCourse,
                  isLoading: state.isSubmitting,
                  onPressed: state.isSubmitting ? null : onSubmit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
