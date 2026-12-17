import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/features/courses/domain/entities/course_content_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_material.dart';
import 'package:grey_board/features/courses/domain/entities/material_module.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_content_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_material_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_content_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_course_materials_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_material_modules_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_material_restrictions_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/upload_course_material_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_content_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_content_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_content_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockContentRepository extends Mock implements ICourseContentRepository {}

void main() {
  late _MockContentRepository repository;
  late StreamController<CourseContentCacheUpdate> updatesController;
  late StreamController<String> removedController;

  final mat1 = CourseMaterial(
    id: 'mat1',
    moduleId: 'm1',
    fileName: 'slides1.pdf',
    filePath: '/uploads/slides1.pdf',
    fileExtension: '.pdf',
    fileSize: 2048,
    orderIndex: 1,
    createdOn: DateTime.utc(2026, 12, 10, 10),
  );
  final mat2 = CourseMaterial(
    id: 'mat2',
    moduleId: 'm1',
    fileName: 'slides2.pdf',
    filePath: '/uploads/slides2.pdf',
    fileExtension: '.pdf',
    fileSize: 4096,
    orderIndex: 2,
    createdOn: DateTime.utc(2026, 12, 10, 11),
  );

  final m1 = MaterialModule(
    moduleId: 'm1',
    courseId: 'c1',
    name: 'Module 1',
    orderIndex: 1,
    createdOn: DateTime.utc(2026, 12, 10, 10),
    materials: [mat1, mat2],
  );
  final m2 = MaterialModule(
    moduleId: 'm2',
    courseId: 'c1',
    name: 'Module 2',
    orderIndex: 2,
    createdOn: DateTime.utc(2026, 12, 10, 11),
    materials: const [],
  );

  setUpAll(() {
    registerFallbackValue(const CreateModuleInput(courseId: 'c1', name: 'M'));
    registerFallbackValue(
      const UpdateModuleInput(courseId: 'c1', moduleId: 'm1', name: 'M'),
    );
    registerFallbackValue(
      const ReorderModulesInput(courseId: 'c1', moduleIds: ['m1']),
    );
    registerFallbackValue(
      const ReorderMaterialsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialIds: ['mat1'],
      ),
    );
    registerFallbackValue(
      const UploadMaterialInput(
        courseId: 'c1',
        moduleId: 'm1',
        file: AttachmentUploadInput(
          filePath: '',
          fileName: 'a.pdf',
          sizeBytes: 10,
          mimeType: 'application/pdf',
        ),
      ),
    );
    registerFallbackValue(
      const UpdateMaterialRestrictionsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialId: 'mat1',
        isDownloadable: false,
        isScreenProtected: false,
      ),
    );
  });

  setUp(() {
    repository = _MockContentRepository();
    updatesController = StreamController<CourseContentCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.contentUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
    when(() => repository.getCachedContentSync('c1')).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  CourseContentBloc buildBloc() => CourseContentBloc(
    courseId: 'c1',
    repository: repository,
    getCourseContentUseCase: GetCourseContentUseCase(repository),
    createModuleUseCase: CreateMaterialModuleUseCase(repository),
    updateModuleUseCase: UpdateMaterialModuleUseCase(repository),
    deleteModuleUseCase: DeleteMaterialModuleUseCase(repository),
    reorderModulesUseCase: ReorderMaterialModulesUseCase(repository),
    uploadMaterialUseCase: UploadCourseMaterialUseCase(repository),
    updateMaterialRestrictionsUseCase: UpdateCourseMaterialRestrictionsUseCase(
      repository,
    ),
    deleteMaterialUseCase: DeleteCourseMaterialUseCase(repository),
    reorderMaterialsUseCase: ReorderCourseMaterialsUseCase(repository),
  );

  test('seeds initial loaded state synchronously from Hive cache', () {
    when(() => repository.getCachedContentSync('c1'))
        .thenReturn(CourseContentCacheSnapshot(items: [m1], isHydrated: true));
    final bloc = buildBloc();
    expect(bloc.state.status, CourseContentStatus.loaded);
    expect(bloc.state.modules, equals([m1]));
    bloc.close();
  });

  blocTest<CourseContentBloc, CourseContentState>(
    'reverts optimistic module reorder and sets reorderErrorType on failure',
    setUp: () {
      when(() => repository.getCachedContentSync('c1')).thenReturn(
        CourseContentCacheSnapshot(items: [m1, m2], isHydrated: true),
      );
      when(() => repository.reorderModules(any()))
          .thenAnswer((_) async => const Left(ServerFailure('Reorder failed')));
    },
    build: buildBloc,
    act: (bloc) => bloc.add(const CourseContentModulesReordered(['m2', 'm1'])),
    expect: () => [
      isA<CourseContentState>()
          .having((s) => s.isReorderingModules, 'reordering', isTrue)
          .having(
            (s) => s.modules.map((m) => m.moduleId).toList(),
            'optimistic order',
            ['m2', 'm1'],
          ),
      isA<CourseContentState>()
          .having((s) => s.isReorderingModules, 'reordering', isFalse)
          .having(
            (s) => s.modules.map((m) => m.moduleId).toList(),
            'reverted order',
            ['m1', 'm2'],
          )
          .having(
            (s) => s.reorderErrorType,
            'error type',
            CourseContentReorderErrorType.modules,
          ),
    ],
  );

  blocTest<CourseContentBloc, CourseContentState>(
    'guards against concurrent module reorder while in-flight',
    setUp: () {
      when(() => repository.getCachedContentSync('c1')).thenReturn(
        CourseContentCacheSnapshot(items: [m1, m2], isHydrated: true),
      );
      when(() => repository.reorderModules(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        return Right([m2, m1]);
      });
    },
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const CourseContentModulesReordered(['m2', 'm1']));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CourseContentModulesReordered(['m1', 'm2']));
    },
    wait: const Duration(milliseconds: 60),
    verify: (_) {
      verify(() => repository.reorderModules(any())).called(1);
    },
  );

  blocTest<CourseContentBloc, CourseContentState>(
    'upload material auto-expands target module and emits submitSuccessTimestamp',
    setUp: () {
      when(
        () => repository.getCachedContentSync('c1'),
      ).thenReturn(CourseContentCacheSnapshot(items: [m1], isHydrated: true));
      when(() => repository.uploadMaterial(any()))
          .thenAnswer((_) async => Right(mat2));
    },
    build: buildBloc,
    act: (bloc) => bloc.add(
      const CourseContentUploadMaterialRequested(
        moduleId: 'm1',
        file: AttachmentUploadInput(
          filePath: '',
          fileName: 'slides2.pdf',
          sizeBytes: 4096,
          mimeType: 'application/pdf',
        ),
      ),
    ),
    verify: (bloc) {
      expect(bloc.state.isUploadingMaterial, isFalse);
      expect(bloc.state.expandedModuleIds, contains('m1'));
      expect(
        bloc.state.lastMutation,
        CourseContentMutationType.materialUploaded,
      );
      expect(bloc.state.submitSuccessTimestamp, isNotNull);
    },
  );

  blocTest<CourseContentBloc, CourseContentState>(
    'updateMaterialRestrictions patches material in state and emits materialRestrictionsUpdated',
    setUp: () {
      when(
        () => repository.getCachedContentSync('c1'),
      ).thenReturn(CourseContentCacheSnapshot(items: [m1], isHydrated: true));
      final updatedMat1 = mat1.copyWith(
        isDownloadable: true,
        isScreenProtected: true,
      );
      when(() => repository.updateMaterialRestrictions(any()))
          .thenAnswer((_) async {
            updatesController.add(
              CourseContentCacheUpdate(
                courseId: 'c1',
                items: [
                  m1.copyWith(materials: [updatedMat1, mat2]),
                ],
              ),
            );
            return Right(updatedMat1);
          });
    },
    build: buildBloc,
    act: (bloc) => bloc.add(
      const CourseContentUpdateMaterialRestrictionsRequested(
        moduleId: 'm1',
        materialId: 'mat1',
        isDownloadable: true,
        isScreenProtected: true,
      ),
    ),
    verify: (bloc) {
      expect(bloc.state.busyMaterialIds, isEmpty);
      expect(
        bloc.state.lastMutation,
        CourseContentMutationType.materialRestrictionsUpdated,
      );
      expect(bloc.state.submitSuccessTimestamp, isNotNull);
      final updatedMat = bloc.state.modules.first.materials.first;
      expect(updatedMat.isDownloadable, isTrue);
      expect(updatedMat.isScreenProtected, isTrue);
    },
  );

  blocTest<CourseContentBloc, CourseContentState>(
    'DEVICE_LOCKED failure does NOT flag accessRevoked and exposes actionErrorCode',
    setUp: () {
      when(() => repository.getModulesWithContent('c1', forceRefresh: false))
          .thenAnswer(
            (_) async => const Left(
              ServerFailure(
                'Locked to device.',
                CourseForbiddenClassifier.deviceLockedCode,
                403,
              ),
            ),
          );
    },
    build: buildBloc,
    act: (bloc) => bloc.add(const CourseContentLoadRequested()),
    verify: (bloc) {
      expect(bloc.state.accessRevoked, isFalse);
      expect(
        bloc.state.actionErrorCode,
        CourseForbiddenClassifier.deviceLockedCode,
      );
    },
  );
}
