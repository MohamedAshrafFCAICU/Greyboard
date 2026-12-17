import 'package:material_ui/material_ui.dart';

/// Central semantic icon registry using Flutter's built-in Material rounded icons.
///
/// Zero external icon font dependencies; add app-specific icons in your own
/// feature modules or extend this registry as needed.
class AppIcons {
  const AppIcons._();

  // Shell Navigation, Drawer & App Bars
  static const IconData home = Icons.home_outlined;
  static const IconData homeFill = Icons.home_rounded;
  static const IconData courses = Icons.menu_book_outlined;
  static const IconData coursesFill = Icons.menu_book_rounded;
  static const IconData archived = Icons.inventory_2_outlined;
  static const IconData archivedFill = Icons.inventory_2_rounded;
  static const IconData unarchive = Icons.unarchive_rounded;
  static const IconData calendar = Icons.calendar_today_outlined;
  static const IconData calendarFill = Icons.calendar_today_rounded;
  static const IconData admin = Icons.admin_panel_settings_outlined;
  static const IconData adminFill = Icons.admin_panel_settings_rounded;
  static const IconData settings = Icons.settings_outlined;
  static const IconData settingsFill = Icons.settings_rounded;
  static const IconData profile = Icons.person_outline_rounded;
  static const IconData profileFill = Icons.person_rounded;
  static const IconData menu = Icons.menu_rounded;
  static const IconData sidebarToggle = Icons.menu_rounded;
  static const IconData moreVert = Icons.more_vert_rounded;
  static const IconData dragHandle = Icons.drag_indicator_rounded;
  static const IconData moveUp = Icons.arrow_upward_rounded;
  static const IconData moveDown = Icons.arrow_downward_rounded;
  static const IconData close = Icons.close_rounded;
  static const IconData clear = Icons.close_rounded;
  static const IconData add = Icons.add_rounded;
  static const IconData remove = Icons.remove_rounded;
  static const IconData search = Icons.search_rounded;

  // Auth, Identity & Form Inputs
  static const IconData email = Icons.mail_rounded;
  static const IconData phone = Icons.phone_rounded;
  static const IconData badge = Icons.badge_rounded;
  static const IconData public = Icons.public_rounded;
  static const IconData key = Icons.key_rounded;
  static const IconData checkCircleOutline = Icons.check_circle_outline_rounded;
  static const IconData copy = Icons.content_paste_rounded;
  static const IconData camera = Icons.photo_camera_rounded;
  static const IconData photoLibrary = Icons.photo_library_rounded;

  // Directional Navigation & Hierarchy (auto-mirrored in RTL)
  static const IconData chevronForward = Icons.chevron_right_rounded;
  static const IconData chevronBack = Icons.chevron_left_rounded;
  static const IconData arrowBack = Icons.arrow_back_rounded;
  static const IconData arrowForward = Icons.arrow_forward_rounded;
  static const IconData chevronRight = Icons.chevron_right_rounded;
  static const IconData chevronLeft = Icons.chevron_left_rounded;
  static const IconData chevronDown = Icons.keyboard_arrow_down_rounded;
  static const IconData chevronUp = Icons.keyboard_arrow_up_rounded;

  // Status, Badges & Feedback
  static const IconData check = Icons.check_rounded;
  static const IconData checkmarkCircle = Icons.check_circle_rounded;
  static const IconData statusInfo = Icons.info_rounded;
  static const IconData statusWarning = Icons.warning_rounded;
  static const IconData statusError = Icons.error_rounded;
  static const IconData horizontalRule = Icons.horizontal_rule_rounded;
  static const IconData verified = Icons.verified_rounded;
  static const IconData sync = Icons.sync_rounded;
  static const IconData pendingSync = Icons.access_time_rounded;

  // Actions
  static const IconData edit = Icons.edit_rounded;
  static const IconData trash = Icons.delete_rounded;
  static const IconData refresh = Icons.refresh_rounded;
  static const IconData logout = Icons.logout_rounded;
  static const IconData upload = Icons.cloud_upload_rounded;
  static const IconData link = Icons.link_rounded;
  static const IconData pin = Icons.push_pin_rounded;
  static const IconData pinOutlined = Icons.push_pin_outlined;
  static const IconData comment = Icons.mode_comment_rounded;
  static const IconData commentOutlined = Icons.chat_bubble_outline_rounded;
  static const IconData commentsOff = Icons.comments_disabled_rounded;
  static const IconData reply = Icons.reply_rounded;
  static const IconData send = Icons.send_rounded;
  static const IconData attachment = Icons.attach_file_rounded;
  static const IconData preview = Icons.visibility_rounded;
  static const IconData filePdf = Icons.picture_as_pdf_rounded;
  static const IconData fileImage = Icons.image_rounded;
  static const IconData fileText = Icons.article_rounded;
  static const IconData fileVideo = Icons.video_file_rounded;
  static const IconData fileAudio = Icons.audio_file_rounded;
  static const IconData fileArchive = Icons.folder_zip_rounded;
  static const IconData fileGeneric = Icons.insert_drive_file_rounded;
  static const IconData moduleFolder = Icons.folder_rounded;
  static const IconData play = Icons.play_arrow_rounded;
  static const IconData pause = Icons.pause_rounded;
  static const IconData replay10 = Icons.replay_10_rounded;
  static const IconData forward10 = Icons.forward_10_rounded;
  static const IconData volumeOn = Icons.volume_up_rounded;
  static const IconData volumeOff = Icons.volume_off_rounded;
  static const IconData fullscreenEnter = Icons.fullscreen_rounded;
  static const IconData fullscreenExit = Icons.fullscreen_exit_rounded;
  static const IconData speed = Icons.speed_rounded;
  static const IconData offlineDownload = Icons.download_for_offline_rounded;
  static const IconData downloadFile = Icons.download_rounded;
  static const IconData reorder = Icons.reorder_rounded;
  static const IconData importExcel = Icons.upload_file_rounded;

  // Courses & Academic Metadata
  static const IconData students = Icons.group_rounded;
  static const IconData waitlist = Icons.schedule_rounded;
  static const IconData personRemove = Icons.person_remove_rounded;
  static const IconData promoteInstructor = Icons.school_rounded;
  static const IconData selectAll = Icons.done_all_rounded;
  static const IconData checklist = Icons.checklist_rounded;
  static const IconData domain = Icons.alternate_email_rounded;
  static const IconData policy = Icons.description_rounded;
  static const IconData grading = Icons.grading_rounded;
  static const IconData visibilityPublic = Icons.public_rounded;
  static const IconData visibilityPrivate = Icons.lock_outline_rounded;
  static const IconData joinByCode = Icons.pin_rounded;
  static const IconData courseCode = Icons.tag_rounded;
  static const IconData announcements = Icons.campaign_rounded;
  static const IconData classwork = Icons.assignment_rounded;
  static const IconData assignmentTurnedIn = Icons.assignment_turned_in_rounded;
  static const IconData quiz = Icons.quiz_rounded;
  static const IconData plagiarism = Icons.plagiarism_rounded;
  static const IconData videocam = Icons.videocam_rounded;
  static const IconData videocamOff = Icons.videocam_off_rounded;
  static const IconData liveSessions = Icons.video_camera_front_rounded;
  static const IconData participantsStrip = Icons.view_sidebar_rounded;
  static const IconData participantsStripOff = Icons.view_sidebar_outlined;
  static const IconData tileView = Icons.grid_view_rounded;
  static const IconData playCircle = Icons.play_circle_rounded;
  static const IconData stopCircle = Icons.stop_circle_rounded;
  static const IconData securityAlert = Icons.gpp_maybe_rounded;
  static const IconData mic = Icons.mic_rounded;
  static const IconData micOff = Icons.mic_off_rounded;
  static const IconData recordDot = Icons.fiber_manual_record_rounded;
  static const IconData shuffle = Icons.shuffle_rounded;
  static const IconData radioChecked = Icons.radio_button_checked_rounded;
  static const IconData radioUnchecked = Icons.radio_button_unchecked_rounded;
  static const IconData shortText = Icons.notes_rounded;
  static const IconData autoGrade = Icons.auto_fix_high_rounded;
  static const IconData flag = Icons.flag_rounded;
  static const IconData code = Icons.code_rounded;
  static const IconData content = Icons.folder_copy_rounded;
  static const IconData grades = Icons.grade_rounded;
  static const IconData attendance = Icons.fact_check_rounded;
  static const IconData qrCode = Icons.qr_code_2_rounded;
  static const IconData qrScanner = Icons.qr_code_scanner_rounded;
  static const IconData flashOn = Icons.flash_on_rounded;
  static const IconData flashOff = Icons.flash_off_rounded;
  static const IconData personAdd = Icons.person_add_alt_1_rounded;
  static const IconData publish = Icons.publish_rounded;
  static const IconData timer = Icons.timer_rounded;
  static const IconData clock = Icons.schedule_rounded;
  static const IconData repeat = Icons.repeat_rounded;
  static const IconData eventNote = Icons.event_note_rounded;
  static const IconData today = Icons.today_rounded;
  static const IconData filterList = Icons.filter_list_rounded;
  static const IconData openInNew = Icons.open_in_new_rounded;
  static const IconData leaveCourse = Icons.exit_to_app_rounded;
  static const IconData capacity = Icons.groups_rounded;

  // Theme & Appearance
  static const IconData appearance = Icons.palette_rounded;
  static const IconData themeLight = Icons.light_mode_rounded;
  static const IconData themeDarkOled = Icons.dark_mode_rounded;
  static const IconData themeObsidianPlum = Icons.auto_awesome_rounded;
  static const IconData themeWarmEspresso = Icons.local_cafe_rounded;
  static const IconData themeMidnightNordic = Icons.nights_stay_rounded;
  static const IconData globe = Icons.language_rounded;
  static const IconData language = Icons.language_rounded;

  // Security, Biometrics & Notifications
  static const IconData shield = Icons.shield_rounded;
  static const IconData lock = Icons.lock_rounded;
  static const IconData lockFill = Icons.lock_rounded;
  static const IconData lockReset = Icons.lock_reset_rounded;
  static const IconData devices = Icons.devices_rounded;
  static const IconData fingerprint = Icons.fingerprint_rounded;
  static const IconData notifications = Icons.notifications_outlined;
  static const IconData notificationsFill = Icons.notifications_rounded;
  static const IconData notificationsOff = Icons.notifications_off_outlined;
  static const IconData systemAnnouncement = Icons.cell_tower_rounded;
  static const IconData calendarAdd = Icons.event_available_rounded;
  static const IconData passwordVisible = Icons.visibility_rounded;
  static const IconData passwordHidden = Icons.visibility_off_rounded;
}
