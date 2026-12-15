import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/cover_image_upload_input.dart';
import '../utils/course_ui_helper.dart';

enum CourseCoverInputMode { upload, url }

/// Shared Step 1 form fields for both `CreateCourseSheet` and
/// `CourseSettingsSheet` covering metadata and cover selection.
class CourseFormStep1Fields extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String keyPrefix;
  final TextEditingController courseNameController;
  final TextEditingController courseCodeController;
  final TextEditingController descriptionController;
  final TextEditingController coverUrlController;
  final CourseCoverInputMode coverMode;
  final CoverImageUploadInput? pickedCover;
  final String? existingCoverImageUrl;
  final bool removeExistingCover;
  final MediaUrlResolver? mediaUrlResolver;
  final String? coverFileError;
  final String? Function(String field) firstFieldError;
  final ValueChanged<CourseCoverInputMode> onCoverModeChanged;
  final VoidCallback onPickCover;
  final VoidCallback onRemoveCover;
  final VoidCallback onContinue;

  const CourseFormStep1Fields({
    super.key,
    required this.formKey,
    this.keyPrefix = 'create_course',
    required this.courseNameController,
    required this.courseCodeController,
    required this.descriptionController,
    required this.coverUrlController,
    required this.coverMode,
    required this.pickedCover,
    this.existingCoverImageUrl,
    this.removeExistingCover = false,
    this.mediaUrlResolver,
    required this.coverFileError,
    required this.firstFieldError,
    required this.onCoverModeChanged,
    required this.onPickCover,
    required this.onRemoveCover,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final resolver = mediaUrlResolver ?? const MediaUrlResolver();
    final resolvedExistingCover = !removeExistingCover
        ? resolver.resolve(existingCoverImageUrl)
        : null;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            key: Key('${keyPrefix}_name_field'),
            controller: courseNameController,
            label: l10n.courseNameLabel,
            hintText: l10n.courseNameHint,
            textInputAction: TextInputAction.next,
            errorText: firstFieldError('courseName'),
            validator: (val) {
              final trimmed = (val ?? '').trim();
              if (trimmed.isEmpty) return l10n.validationCourseNameRequired;
              if (trimmed.length > CourseUiHelper.maxCourseNameLength) {
                return l10n.validationCourseNameMax;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: Key('${keyPrefix}_code_field'),
            controller: courseCodeController,
            label: l10n.courseCodeLabel,
            hintText: l10n.courseCodeHint,
            textInputAction: TextInputAction.next,
            errorText: firstFieldError('courseCode'),
            validator: (val) {
              final trimmed = (val ?? '').trim();
              if (trimmed.length > CourseUiHelper.maxCourseCodeLength) {
                return l10n.validationCourseCodeMax;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: Key('${keyPrefix}_description_field'),
            controller: descriptionController,
            label: l10n.courseDescriptionLabel,
            hintText: l10n.courseDescriptionHint,
            minLines: 3,
            maxLines: 5,
            errorText: firstFieldError('description'),
            validator: (val) {
              final trimmed = (val ?? '').trim();
              if (trimmed.length > CourseUiHelper.maxDescriptionLength) {
                return l10n.validationDescriptionMax;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.courseCoverLabel,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.courseCoverHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSegmentedTabs<CourseCoverInputMode>(
            activeValue: coverMode,
            onChanged: onCoverModeChanged,
            items: [
              AppSegmentedTabItem(
                buttonKey: Key('${keyPrefix}_cover_mode_upload'),
                value: CourseCoverInputMode.upload,
                label: l10n.coverModeUpload,
                icon: AppIcons.upload,
              ),
              AppSegmentedTabItem(
                buttonKey: Key('${keyPrefix}_cover_mode_url'),
                value: CourseCoverInputMode.url,
                label: l10n.coverModeUrl,
                icon: AppIcons.link,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (coverMode == CourseCoverInputMode.upload)
            _CoverUploadCard(
              keyPrefix: keyPrefix,
              pickedCover: pickedCover,
              resolvedExistingCoverUrl: resolvedExistingCover,
              coverFileError: coverFileError,
              onPickCover: onPickCover,
              onRemoveCover: onRemoveCover,
            )
          else
            AppTextField(
              key: Key('${keyPrefix}_cover_url_field'),
              controller: coverUrlController,
              label: l10n.coverUrlLabel,
              hintText: l10n.coverUrlHint,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              errorText: firstFieldError('coverImageUrl'),
              validator: (val) {
                if (!CourseUiHelper.isValidHttpUrl(val ?? '')) {
                  return l10n.validationCoverUrlInvalid;
                }
                return null;
              },
            ),
          const SizedBox(height: AppSpacing.lg),
          AppActionButton(
            key: Key('${keyPrefix}_continue_button'),
            label: l10n.continueAction,
            icon: AppIcons.arrowForward,
            onPressed: onContinue,
          ),
        ],
      ),
    );
  }
}

class _CoverUploadCard extends StatelessWidget {
  final String keyPrefix;
  final CoverImageUploadInput? pickedCover;
  final String? resolvedExistingCoverUrl;
  final String? coverFileError;
  final VoidCallback onPickCover;
  final VoidCallback onRemoveCover;

  const _CoverUploadCard({
    required this.keyPrefix,
    required this.pickedCover,
    required this.resolvedExistingCoverUrl,
    required this.coverFileError,
    required this.onPickCover,
    required this.onRemoveCover,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasPickedFile = pickedCover != null;
    final hasExistingRemote =
        !hasPickedFile &&
        resolvedExistingCoverUrl != null &&
        resolvedExistingCoverUrl!.isNotEmpty;
    final hasAnyCover = hasPickedFile || hasExistingRemote;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          borderColor: coverFileError != null ? theme.colorScheme.error : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasPickedFile && pickedCover!.bytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: AspectRatio(
                    aspectRatio: 2.4,
                    child: Image.memory(pickedCover!.bytes!, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '\u2066${pickedCover!.fileName}\u2069',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ] else if (hasExistingRemote) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: AspectRatio(
                    aspectRatio: 2.4,
                    child: Image.network(
                      resolvedExistingCoverUrl!,
                      fit: BoxFit.cover,
                      cacheWidth: 960,
                      cacheHeight: 400,
                      errorBuilder: (_, _, _) => Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                        alignment: Alignment.center,
                        child: Icon(
                          AppIcons.coursesFill,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.keepExistingCoverHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: AppActionButton(
                      key: Key('${keyPrefix}_pick_cover_button'),
                      label: hasAnyCover
                          ? l10n.changeCoverImageAction
                          : l10n.chooseCoverImageAction,
                      icon: AppIcons.photoLibrary,
                      variant: AppButtonVariant.secondary,
                      height: 44,
                      onPressed: onPickCover,
                    ),
                  ),
                  if (hasAnyCover) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppActionButton(
                      key: Key('${keyPrefix}_remove_cover_button'),
                      label: l10n.removeCoverImageAction,
                      icon: AppIcons.trash,
                      variant: AppButtonVariant.tonalDanger,
                      isFullWidth: false,
                      height: 44,
                      onPressed: onRemoveCover,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (coverFileError != null) ...[
          const SizedBox(height: 6),
          Text(
            coverFileError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
