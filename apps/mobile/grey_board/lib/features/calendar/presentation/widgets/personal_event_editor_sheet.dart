import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_inputs.dart';
import '../bloc/calendar_bloc.dart';
import '../bloc/calendar_event.dart';
import '../bloc/calendar_state.dart';
import '../utils/calendar_ui_helper.dart';
import 'personal_event_editor_parts.dart';

/// Create/Edit modal sheet for Personal Calendar events using Greyboard's
/// [AppEditorSheet] and Root-Navigator Post-Pop Toast Pattern.
class PersonalEventEditorSheet extends StatefulWidget {
  final CalendarBloc bloc;
  final CalendarEvent? existingEvent;
  final DateTime? initialDate;

  const PersonalEventEditorSheet({
    super.key,
    required this.bloc,
    this.existingEvent,
    this.initialDate,
  });

  static Future<void> showAndCreate(
    BuildContext context, {
    required CalendarBloc bloc,
    DateTime? initialDate,
  }) async {
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.calendarCreateEventTitle,
      child: PersonalEventEditorSheet(bloc: bloc, initialDate: initialDate),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(
        context,
        context.l10n.calendarEventCreatedToast,
      );
      bloc.add(const CalendarFeedbackCleared());
    }
  }

  static Future<void> showAndEdit(
    BuildContext context, {
    required CalendarBloc bloc,
    required CalendarEvent event,
  }) async {
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.calendarEditEventTitle,
      child: PersonalEventEditorSheet(bloc: bloc, existingEvent: event),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(
        context,
        context.l10n.calendarEventUpdatedToast,
      );
      bloc.add(const CalendarFeedbackCleared());
    }
  }

  @override
  State<PersonalEventEditorSheet> createState() =>
      _PersonalEventEditorSheetState();
}

class _PersonalEventEditorSheetState extends State<PersonalEventEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _startLocal;
  late DateTime _endLocal;
  late String _selectedColorHex;
  bool _isRecurring = false;
  DateTime? _recurrenceEndDate;
  bool _updateAllInGroup = false;
  String? _inlineValidationError;

  bool get _isEditing => widget.existingEvent != null;

  bool get _isRecurringEdit =>
      _isEditing &&
      (widget.existingEvent?.isRecurring ?? false) &&
      widget.existingEvent?.recurrenceGroupId != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEvent;
    final base = (widget.initialDate ?? DateTime.now()).toLocal();
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _startLocal =
        existing?.startDateTime.toLocal() ??
        DateTime(base.year, base.month, base.day, 9, 0);
    _endLocal =
        existing?.endDateTime.toLocal() ??
        _startLocal.add(const Duration(hours: 1));
    _selectedColorHex =
        existing?.colorHex ?? CalendarUiHelper.colorPresets.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _applyDateTimeUpdate(DateTime next, {required bool isStart}) {
    setState(() {
      _inlineValidationError = null;
      if (isStart) {
        final duration = _endLocal.difference(_startLocal);
        _startLocal = next;
        if (!_endLocal.isAfter(_startLocal)) {
          _endLocal = _startLocal.add(
            duration.inMinutes > 0 ? duration : const Duration(hours: 1),
          );
        }
      } else {
        _endLocal = next;
      }
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final initial = isStart ? _startLocal : _endLocal;
    final firstDate = DateTime(CalendarGridHelper.minCalendarYear, 1, 1);
    final lastDate = DateTime(CalendarGridHelper.maxCalendarYear, 12, 31);
    final safeInitial = CalendarGridHelper.clampDate(
      initial,
      firstDate,
      lastDate,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    _applyDateTimeUpdate(
      DateTime(
        picked.year,
        picked.month,
        picked.day,
        initial.hour,
        initial.minute,
      ),
      isStart: isStart,
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final initial = isStart ? _startLocal : _endLocal;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (picked == null || !mounted) return;
    _applyDateTimeUpdate(
      DateTime(
        initial.year,
        initial.month,
        initial.day,
        picked.hour,
        picked.minute,
      ),
      isStart: isStart,
    );
  }

  Future<void> _pickRecurrenceEndDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final firstAllowed = DateTime(CalendarGridHelper.minCalendarYear, 1, 1);
    final lastDate = DateTime(CalendarGridHelper.maxCalendarYear, 12, 31);
    final minDate = CalendarGridHelper.clampDate(
      _endLocal,
      firstAllowed,
      lastDate,
    );
    final candidate =
        _recurrenceEndDate ??
        DateTime(_endLocal.year, _endLocal.month, _endLocal.day + 28);
    final safeInitial = CalendarGridHelper.clampDate(
      candidate,
      minDate,
      lastDate,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: minDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _inlineValidationError = null;
      _recurrenceEndDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        23,
        59,
      );
    });
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    if (!_updateAllInGroup && !_endLocal.isAfter(_startLocal)) {
      setState(
        () => _inlineValidationError = l10n.calendarValidationEndAfterStart,
      );
      return;
    }

    if (!_isEditing && _isRecurring) {
      if (_recurrenceEndDate == null) {
        setState(
          () => _inlineValidationError =
              l10n.calendarValidationRecurrenceRequired,
        );
        return;
      }
      if (!_recurrenceEndDate!.isAfter(_endLocal)) {
        setState(
          () => _inlineValidationError =
              l10n.calendarValidationRecurrenceAfterEnd,
        );
        return;
      }
    }

    setState(() => _inlineValidationError = null);
    final title = _titleController.text.trim();
    final desc = _descriptionController.text.trim();

    if (_isEditing) {
      final existing = widget.existingEvent!;
      widget.bloc.add(
        CalendarUpdateRequested(
          UpdatePersonalEventInput(
            eventId: existing.id,
            title: title,
            description: desc.isEmpty ? null : desc,
            startDateTime: _updateAllInGroup
                ? existing.startDateTime
                : _startLocal.toUtc(),
            endDateTime: _updateAllInGroup
                ? existing.endDateTime
                : _endLocal.toUtc(),
            colorHex: _selectedColorHex,
            updateAllInGroup: _updateAllInGroup,
            recurrenceGroupId: existing.recurrenceGroupId,
          ),
        ),
      );
    } else {
      widget.bloc.add(
        CalendarCreateRequested(
          CreatePersonalEventInput(
            title: title,
            description: desc.isEmpty ? null : desc,
            startDateTime: _startLocal.toUtc(),
            endDateTime: _endLocal.toUtc(),
            colorHex: _selectedColorHex,
            isRecurring: _isRecurring,
            recurrenceEndDate: _isRecurring
                ? _recurrenceEndDate?.toUtc()
                : null,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return BlocProvider<CalendarBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<CalendarBloc, CalendarState>(
        listenWhen: (prev, curr) =>
            prev.submitSuccessTimestamp != curr.submitSuccessTimestamp ||
            (prev.actionTimestamp != curr.actionTimestamp &&
                curr.actionError != null),
        listener: (context, state) {
          if (state.submitSuccessTimestamp != null) {
            Navigator.of(context).pop(true);
          }
        },
        builder: (context, state) {
          final errorText =
              _inlineValidationError ??
              (state.actionError != null
                  ? CalendarUiHelper.resolveActionError(state, l10n)
                  : null);
          final dateTimeEnabled = !state.isSubmitting && !_updateAllInGroup;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (errorText != null && errorText.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: AppContentCard(
                              borderColor: theme.colorScheme.error,
                              padding: const EdgeInsets.all(AppSpacing.sm + 4),
                              child: Text(
                                errorText,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        AppTextField(
                          key: const Key('personal_calendar_event_title_field'),
                          controller: _titleController,
                          label: l10n.calendarEventTitleLabel,
                          hintText: l10n.calendarEventTitleHint,
                          maxLength: CalendarUiHelper.maxTitleLength,
                          autofocus: !_isEditing,
                          enabled: !state.isSubmitting,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            final t = v?.trim() ?? '';
                            if (t.isEmpty) {
                              return l10n.calendarValidationTitleRequired;
                            }
                            if (t.length > CalendarUiHelper.maxTitleLength) {
                              return l10n.calendarValidationTitleMax;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          key: const Key(
                            'personal_calendar_event_description_field',
                          ),
                          controller: _descriptionController,
                          label: l10n.calendarEventDescriptionLabel,
                          hintText: l10n.calendarEventDescriptionHint,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: CalendarUiHelper.maxDescriptionLength,
                          enabled: !state.isSubmitting,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        PersonalColorSwatchesRow(
                          selectedHex: _selectedColorHex,
                          enabled: !state.isSubmitting,
                          onSelected: (hex) =>
                              setState(() => _selectedColorHex = hex),
                        ),
                        if (_isRecurringEdit) ...[
                          const SizedBox(height: AppSpacing.md),
                          PersonalRecurringUpdateScopeSection(
                            updateAllInGroup: _updateAllInGroup,
                            enabled: !state.isSubmitting,
                            onChanged: (val) =>
                                setState(() => _updateAllInGroup = val),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        PersonalDateTimeRow(
                          label: l10n.calendarStartDateTimeLabel,
                          dateValue: _startLocal,
                          timeText:
                              '\u2066${DateFormat.jm(locale).format(_startLocal)}\u2069',
                          enabled: dateTimeEnabled,
                          onDateTap: () => _pickDate(isStart: true),
                          onTimeTap: () => _pickTime(isStart: true),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        PersonalDateTimeRow(
                          label: l10n.calendarEndDateTimeLabel,
                          dateValue: _endLocal,
                          timeText:
                              '\u2066${DateFormat.jm(locale).format(_endLocal)}\u2069',
                          enabled: dateTimeEnabled,
                          onDateTap: () => _pickDate(isStart: false),
                          onTimeTap: () => _pickTime(isStart: false),
                        ),
                        if (!_isEditing) ...[
                          const SizedBox(height: AppSpacing.md),
                          PersonalWeeklyRecurrenceSection(
                            isRecurring: _isRecurring,
                            recurrenceEndDate: _recurrenceEndDate,
                            enabled: !state.isSubmitting,
                            onToggled: (val) => setState(() {
                              _isRecurring = val;
                              if (val && _recurrenceEndDate == null) {
                                _recurrenceEndDate = DateTime(
                                  _endLocal.year,
                                  _endLocal.month,
                                  _endLocal.day + 28,
                                  23,
                                  59,
                                );
                              }
                            }),
                            onPickEndDate: _pickRecurrenceEndDate,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    AppActionButton(
                      label: l10n.cancel,
                      variant: AppButtonVariant.outline,
                      isFullWidth: false,
                      onPressed: state.isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppActionButton(
                        key: const Key('personal_calendar_event_submit_button'),
                        label: _isEditing
                            ? l10n.saveChangesAction
                            : l10n.calendarAddEventAction,
                        loadingLabel: l10n.calendarSavingLabel,
                        isLoading: state.isSubmitting,
                        onPressed: state.isSubmitting ? null : _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
