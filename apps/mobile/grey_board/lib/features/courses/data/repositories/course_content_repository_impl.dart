import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/course_content_inputs.dart';
import '../../domain/entities/course_material.dart';
import '../../domain/entities/material_module.dart';
import '../../domain/repositories/i_course_content_repository.dart';
import '../datasources/course_content_local_data_source.dart';
import '../datasources/course_content_remote_data_source.dart';
import '../models/material_module_model.dart';

/// Tier-2 Encrypted SWR + Tier-3 Security-Locked repository for Course Content
/// (Modules & Materials).
class CourseContentRepositoryImpl implements ICourseContentRepository {
  final ICourseContentLocalDataSource localDataSource;
  final ICourseContentRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, List<MaterialModule>>>>
  _inFlightLoads = <String, Future<Either<Failure, List<MaterialModule>>>>{};
  final StreamController<CourseContentCacheUpdate> _updatesController =
      StreamController<CourseContentCacheUpdate>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _contentPurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseContentRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _contentPurgedSub = securityPurger.contentPurgedEvents.listen(
      _onContentPurged,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onContentPurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.endsWith('::content::$trimmed'));
    _inFlightLoads.remove(trimmed);
    _emitListUpdate(trimmed, const <MaterialModule>[]);
  }

  void _onCoursePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.endsWith('::content::$trimmed'));
    _inFlightLoads.remove(trimmed);
    if (!_courseRemovedController.isClosed) {
      _courseRemovedController.add(trimmed);
    }
  }

  @override
  Stream<CourseContentCacheUpdate> get contentUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  CourseContentCacheSnapshot? getCachedContentSync(String courseId) =>
      localDataSource.getCachedContentSync(courseId);

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
  }

  String _scopeKey(String userId, String courseId) =>
      '$userId::content::${courseId.trim()}';

  bool get _isArabic {
    try {
      return storageService.getLanguage().toLowerCase() == 'ar';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Either<Failure, List<MaterialModule>>> getModulesWithContent(
    String courseId, {
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedModules(trimmedId);
      return Future.value(
        Right(
          List<MaterialModule>.unmodifiable(cached.map((m) => m.toEntity())),
        ),
      );
    }

    if (_inFlightLoads.containsKey(trimmedId)) {
      return _inFlightLoads[trimmedId]!;
    }

    final future = _fetchAndCacheList(trimmedId, capturedUserId);
    _inFlightLoads[trimmedId] = future;
    return future;
  }

  Future<Either<Failure, List<MaterialModule>>> _fetchAndCacheList(
    String courseId,
    String capturedUserId,
  ) async {
    try {
      return await _runGuarded(courseId, capturedUserId, () async {
        final models = await remoteDataSource.getModulesWithContent(
          courseId,
          isArabic: _isArabic,
        );
        if (_sessionChanged(capturedUserId)) {
          return const Left(CacheFailure('Session changed mid-flight.'));
        }
        final saved = await localDataSource.replaceModules(courseId, models);
        _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
        final entities = _toEntities(saved);
        _emitListUpdate(courseId, entities);
        return Right(entities);
      });
    } finally {
      _inFlightLoads.remove(courseId);
    }
  }

  @override
  Future<Either<Failure, MaterialModule>> createModule(
    CreateModuleInput input,
  ) {
    final courseId = input.courseId.trim();
    return _runGuarded(courseId, storageService.activeUserId, () async {
      final model = await remoteDataSource.createModule(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.upsertModule(courseId, model);
      _emitListUpdate(courseId, _toEntities(updated));
      return Right(model.toEntity());
    });
  }

  @override
  Future<Either<Failure, MaterialModule>> updateModule(
    UpdateModuleInput input,
  ) {
    final courseId = input.courseId.trim();
    return _runGuarded(courseId, storageService.activeUserId, () async {
      final model = await remoteDataSource.updateModule(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.upsertModule(courseId, model);
      _emitListUpdate(courseId, _toEntities(updated));
      final entity =
          updated
              .where((m) => m.moduleId == model.moduleId)
              .firstOrNull
              ?.toEntity() ??
          model.toEntity();
      return Right(entity);
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteModule(String courseId, String moduleId) {
    final cId = courseId.trim();
    return _runGuarded(cId, storageService.activeUserId, () async {
      await remoteDataSource.deleteModule(cId, moduleId.trim());
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final result = await localDataSource.removeModule(cId, moduleId.trim());
      _emitListUpdate(cId, _toEntities(result.modules));
      return const Right(unit);
    });
  }

  @override
  Future<Either<Failure, List<MaterialModule>>> reorderModules(
    ReorderModulesInput input,
  ) {
    final courseId = input.courseId.trim();
    return _runGuarded(courseId, storageService.activeUserId, () async {
      final models = await remoteDataSource.reorderModules(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.reorderModules(courseId, models);
      final entities = _toEntities(updated);
      _emitListUpdate(courseId, entities);
      return Right(entities);
    });
  }

  @override
  Future<Either<Failure, CourseMaterial>> uploadMaterial(
    UploadMaterialInput input,
  ) {
    final courseId = input.courseId.trim();
    return _runGuarded(courseId, storageService.activeUserId, () async {
      final model = await remoteDataSource.uploadMaterial(input);
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.appendMaterial(
        courseId,
        input.moduleId.trim(),
        model,
      );
      _emitListUpdate(courseId, _toEntities(updated));
      return Right(model.toEntity());
    });
  }

  @override
  Future<Either<Failure, CourseMaterial>> updateMaterialRestrictions(
    UpdateMaterialRestrictionsInput input,
  ) {
    final courseId = input.courseId.trim();
    return _runGuarded(courseId, storageService.activeUserId, () async {
      final model = await remoteDataSource.updateMaterialRestrictions(input);
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.updateMaterial(
        courseId,
        input.moduleId.trim(),
        model,
      );
      _emitListUpdate(courseId, _toEntities(updated));
      return Right(model.toEntity());
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteMaterial(
    String courseId,
    String moduleId,
    String materialId,
  ) {
    final cId = courseId.trim();
    return _runGuarded(cId, storageService.activeUserId, () async {
      await remoteDataSource.deleteMaterial(
        cId,
        moduleId.trim(),
        materialId.trim(),
      );
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.removeMaterial(
        cId,
        moduleId.trim(),
        materialId.trim(),
      );
      _emitListUpdate(cId, _toEntities(updated));
      return const Right(unit);
    });
  }

  @override
  Future<Either<Failure, List<CourseMaterial>>> reorderMaterials(
    ReorderMaterialsInput input,
  ) {
    final courseId = input.courseId.trim();
    return _runGuarded(courseId, storageService.activeUserId, () async {
      final models = await remoteDataSource.reorderMaterials(input);
      if (_sessionChanged(storageService.activeUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final updated = await localDataSource.reorderMaterials(
        courseId,
        input.moduleId.trim(),
        models,
      );
      _emitListUpdate(courseId, _toEntities(updated));
      return Right(
        List<CourseMaterial>.unmodifiable(models.map((m) => m.toEntity())),
      );
    });
  }

  Future<Either<Failure, T>> _runGuarded<T>(
    String courseId,
    String capturedUserId,
    Future<Either<Failure, T>> Function() action,
  ) async {
    try {
      final res = await action();
      return res;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        return const Left(AuthCancelledFailure('Upload cancelled'));
      }
      return Left(ServerFailure(e.message ?? 'Request failed'));
    } on MediaValidationFailure catch (e) {
      return Left(_mapMediaFailure(e));
    } on CourseAccessRevokedException catch (e) {
      _hydratedScopes.removeWhere((s) => s.endsWith('::content::$courseId'));
      _inFlightLoads.remove(courseId);
      await securityPurger.purgeCourse(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  List<MaterialModule> _toEntities(List<MaterialModuleModel> models) =>
      List<MaterialModule>.unmodifiable(models.map((m) => m.toEntity()));

  void _emitListUpdate(String courseId, List<MaterialModule> items) {
    if (!_updatesController.isClosed) {
      _updatesController.add(
        CourseContentCacheUpdate(courseId: courseId, items: items),
      );
    }
  }

  MediaInputFailure _mapMediaFailure(MediaValidationFailure failure) {
    final mapped = switch (failure.code) {
      MediaValidationErrorCode.unreadable => MediaInputErrorCode.unreadable,
      MediaValidationErrorCode.emptyFile => MediaInputErrorCode.emptyFile,
      MediaValidationErrorCode.disallowedExtension =>
        MediaInputErrorCode.disallowedExtension,
      MediaValidationErrorCode.suspiciousFileName =>
        MediaInputErrorCode.suspiciousFileName,
      MediaValidationErrorCode.fileTooLarge => MediaInputErrorCode.fileTooLarge,
      MediaValidationErrorCode.invalidSignature =>
        MediaInputErrorCode.invalidSignature,
    };
    return MediaInputFailure(mapped, failure.message);
  }

  Failure _mapServerException(ServerException e) {
    if (e.statusCode == 413) {
      return const MediaInputFailure(
        MediaInputErrorCode.fileTooLarge,
        'File exceeds the maximum allowed upload size.',
      );
    }
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) return AuthFailure(e.message);
    if (e.statusCode == 404) return NotFoundFailure(e.message);
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  Future<void> dispose() async {
    await _contentPurgedSub?.cancel();
    await _coursePurgedSub?.cancel();
    await _updatesController.close();
    await _courseRemovedController.close();
  }
}
