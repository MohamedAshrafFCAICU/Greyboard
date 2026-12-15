import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../../domain/usecases/create_announcement_usecase.dart';
import '../../domain/usecases/delete_announcement_usecase.dart';
import '../../domain/usecases/get_announcement_detail_usecase.dart';
import '../../domain/usecases/get_announcements_usecase.dart';
import '../../domain/usecases/update_announcement_usecase.dart';
import 'announcements_event.dart';
import 'announcements_state.dart';

class AnnouncementsBlocParams {
  final String courseId;

  const AnnouncementsBlocParams({required this.courseId});
}

class AnnouncementsBloc extends Bloc<AnnouncementsEvent, AnnouncementsState> {
  final String courseId;
  final IAnnouncementRepository repository;
  final GetAnnouncementsUseCase getAnnouncementsUseCase;
  final GetAnnouncementDetailUseCase getAnnouncementDetailUseCase;
  final CreateAnnouncementUseCase createAnnouncementUseCase;
  final UpdateAnnouncementUseCase updateAnnouncementUseCase;
  final DeleteAnnouncementUseCase deleteAnnouncementUseCase;

  int _loadSeq = 0;
  StreamSubscription<AnnouncementsCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  AnnouncementsBloc({
    required this.courseId,
    required this.repository,
    required this.getAnnouncementsUseCase,
    required this.getAnnouncementDetailUseCase,
    required this.createAnnouncementUseCase,
    required this.updateAnnouncementUseCase,
    required this.deleteAnnouncementUseCase,
  }) : super(_seedInitialState(repository: repository, courseId: courseId)) {
    on<AnnouncementsLoadRequested>(_onLoadRequested);
    on<AnnouncementExpansionToggled>(_onExpansionToggled);
    on<AnnouncementPrepareEditRequested>(_onPrepareEditRequested);
    on<AnnouncementEditPromptConsumed>(_onEditPromptConsumed);
    on<AnnouncementCreateRequested>(_onCreateRequested);
    on<AnnouncementUpdateRequested>(_onUpdateRequested);
    on<AnnouncementPinToggled>(_onPinToggled);
    on<AnnouncementDeleteRequested>(_onDeleteRequested);
    on<AnnouncementsUpdatedFromStream>(_onUpdatedFromStream);
    on<AnnouncementsCourseRemovedFromStream>(_onCourseRemovedFromStream);
    on<AnnouncementsFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.announcementsUpdates.listen((update) {
      if (update.courseId == courseId.trim()) {
        add(AnnouncementsUpdatedFromStream(update.items));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const AnnouncementsCourseRemovedFromStream());
      }
    });
  }

  static AnnouncementsState _seedInitialState({
    required IAnnouncementRepository repository,
    required String courseId,
  }) {
    final snapshot = repository.getCachedAnnouncementsSync(courseId);
    if (snapshot != null) {
      return AnnouncementsState(
        status: AnnouncementsStatus.loaded,
        announcements: snapshot.items,
      );
    }
    return const AnnouncementsState();
  }

  Future<void> _onLoadRequested(
    AnnouncementsLoadRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasVisible = state.hasVisibleContent;

    if (hasVisible) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.clearedFeedback().copyWith(status: AnnouncementsStatus.loading),
      );
    }

    final result = await getAnnouncementsUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              isRefreshing: false,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        if (hasVisible) {
          if (!event.forceRefresh && failure.isPassiveConnectivityFailure) {
            emit(state.copyWith(isRefreshing: false));
            return;
          }
          emit(
            state.copyWith(
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: AnnouncementsStatus.error,
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (items) {
        emit(
          state.copyWith(
            status: AnnouncementsStatus.loaded,
            announcements: items,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  Future<void> _onExpansionToggled(
    AnnouncementExpansionToggled event,
    Emitter<AnnouncementsState> emit,
  ) async {
    final id = event.announcementId;
    final nextExpanded = Set<String>.of(state.expandedIds);
    final isExpanding = !nextExpanded.contains(id);
    if (isExpanding) {
      nextExpanded.add(id);
    } else {
      nextExpanded.remove(id);
    }
    emit(state.copyWith(expandedIds: nextExpanded));

    if (!isExpanding) return;

    final target = state.announcements.firstWhereOrNull((a) => a.id == id);
    if (target == null ||
        !target.needsDetailFetchForAttachments ||
        state.loadingDetailIds.contains(id)) {
      return;
    }

    final nextLoading = Set<String>.of(state.loadingDetailIds)..add(id);
    emit(state.copyWith(loadingDetailIds: nextLoading));

    final result = await getAnnouncementDetailUseCase(courseId, id);

    final afterLoading = Set<String>.of(state.loadingDetailIds)..remove(id);
    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              loadingDetailIds: afterLoading,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            loadingDetailIds: afterLoading,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (_) {
        emit(state.copyWith(loadingDetailIds: afterLoading));
      },
    );
  }

  Future<void> _onPrepareEditRequested(
    AnnouncementPrepareEditRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    final id = event.announcementId;
    final target = state.announcements.firstWhereOrNull((a) => a.id == id);
    if (target == null) return;

    if (!target.needsDetailFetchForAttachments) {
      emit(
        state.copyWith(
          readyToEditAnnouncement: FieldUpdate<CourseAnnouncement?>(target),
          editTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }

    if (state.busyAnnouncementIds.contains(id)) return;
    final nextBusy = Set<String>.of(state.busyAnnouncementIds)..add(id);
    emit(state.copyWith(busyAnnouncementIds: nextBusy));

    final result = await getAnnouncementDetailUseCase(courseId, id);
    final afterBusy = Set<String>.of(state.busyAnnouncementIds)..remove(id);

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              busyAnnouncementIds: afterBusy,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            busyAnnouncementIds: afterBusy,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (detail) {
        emit(
          state.copyWith(
            busyAnnouncementIds: afterBusy,
            readyToEditAnnouncement: FieldUpdate<CourseAnnouncement?>(detail),
            editTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onEditPromptConsumed(
    AnnouncementEditPromptConsumed event,
    Emitter<AnnouncementsState> emit,
  ) {
    emit(
      state.copyWith(
        readyToEditAnnouncement: const FieldUpdate<CourseAnnouncement?>(null),
        editTriggerTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }

  Future<void> _onCreateRequested(
    AnnouncementCreateRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.clearedFeedback().copyWith(
        isSubmitting: true,
        editorSuccess: false,
      ),
    );

    final result = await createAnnouncementUseCase(event.input);
    result.fold((failure) => _emitEditorFailure(emit, failure), (created) {
      final nextExpanded = Set<String>.of(state.expandedIds)..add(created.id);
      emit(
        state.copyWith(
          isSubmitting: false,
          editorSuccess: true,
          expandedIds: nextExpanded,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _onUpdateRequested(
    AnnouncementUpdateRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.clearedFeedback().copyWith(
        isSubmitting: true,
        editorSuccess: false,
      ),
    );

    final result = await updateAnnouncementUseCase(event.input);
    result.fold((failure) => _emitEditorFailure(emit, failure), (_) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorSuccess: true,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _onPinToggled(
    AnnouncementPinToggled event,
    Emitter<AnnouncementsState> emit,
  ) async {
    final target = event.announcement;
    if (state.busyAnnouncementIds.contains(target.id)) return;

    final nextBusy = Set<String>.of(state.busyAnnouncementIds)..add(target.id);
    emit(state.copyWith(busyAnnouncementIds: nextBusy));

    final result = await updateAnnouncementUseCase(
      UpdateAnnouncementInput(
        courseId: courseId,
        announcementId: target.id,
        title: target.title,
        content: target.content,
        isPinned: !target.isPinned,
        allowComments: target.allowComments,
      ),
    );

    final afterBusy = Set<String>.of(state.busyAnnouncementIds)
      ..remove(target.id);
    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              busyAnnouncementIds: afterBusy,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            busyAnnouncementIds: afterBusy,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (_) {
        emit(state.copyWith(busyAnnouncementIds: afterBusy));
      },
    );
  }

  Future<void> _onDeleteRequested(
    AnnouncementDeleteRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    final id = event.announcementId;
    if (state.busyAnnouncementIds.contains(id)) return;

    final nextBusy = Set<String>.of(state.busyAnnouncementIds)..add(id);
    emit(state.copyWith(busyAnnouncementIds: nextBusy));

    final result = await deleteAnnouncementUseCase(courseId, id);
    final afterBusy = Set<String>.of(state.busyAnnouncementIds)..remove(id);

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              busyAnnouncementIds: afterBusy,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            busyAnnouncementIds: afterBusy,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (_) {
        final nextExpanded = Set<String>.of(state.expandedIds)..remove(id);
        emit(
          state.copyWith(
            busyAnnouncementIds: afterBusy,
            expandedIds: nextExpanded,
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _emitEditorFailure(Emitter<AnnouncementsState> emit, Failure failure) {
    if (failure is CourseAccessRevokedFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          accessRevoked: true,
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    if (failure is MediaInputFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorMediaErrorCode: FieldUpdate<MediaInputErrorCode?>(failure.code),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    if (failure is ValidationFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorFieldErrors: failure.fieldErrors ?? const {},
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        isSubmitting: false,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onUpdatedFromStream(
    AnnouncementsUpdatedFromStream event,
    Emitter<AnnouncementsState> emit,
  ) {
    emit(
      state.copyWith(
        status: AnnouncementsStatus.loaded,
        announcements: event.items,
        isRefreshing: false,
      ),
    );
  }

  void _onCourseRemovedFromStream(
    AnnouncementsCourseRemovedFromStream event,
    Emitter<AnnouncementsState> emit,
  ) {
    if (state.accessRevoked) return;
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    AnnouncementsFeedbackCleared event,
    Emitter<AnnouncementsState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
