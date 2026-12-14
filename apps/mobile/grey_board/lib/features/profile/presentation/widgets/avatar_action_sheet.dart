import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../domain/entities/user_profile.dart';

/// Opens the avatar source chooser sheet (Gallery, Camera, and optional Remove).
Future<void> showAvatarActionSheet(
  BuildContext context, {
  required UserProfile profile,
  required ValueChanged<ImageSource> onPickSource,
  required VoidCallback onRemovePhoto,
}) async {
  HapticFeedback.lightImpact();
  final hasPicture =
      profile.pictureUrl != null && profile.pictureUrl!.trim().isNotEmpty;

  await showAppModalBottomSheet<void>(
    context: context,
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      final sheetL10n = sheetCtx.l10n;

      return AppBottomSheetSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  sheetL10n.avatarSheetTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('avatar_action_gallery'),
              leading: const Icon(AppIcons.photoLibrary),
              title: Text(sheetL10n.chooseFromGalleryAction),
              onTap: () {
                Navigator.of(sheetCtx).pop();
                onPickSource(ImageSource.gallery);
              },
            ),
            ListTile(
              key: const Key('avatar_action_camera'),
              leading: const Icon(AppIcons.camera),
              title: Text(sheetL10n.takePhotoAction),
              onTap: () {
                Navigator.of(sheetCtx).pop();
                onPickSource(ImageSource.camera);
              },
            ),
            if (hasPicture)
              ListTile(
                key: const Key('avatar_action_remove'),
                leading: Icon(AppIcons.trash, color: theme.colorScheme.error),
                title: Text(
                  sheetL10n.removePhotoAction,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onRemovePhoto();
                },
              ),
          ],
        ),
      );
    },
  );
}
