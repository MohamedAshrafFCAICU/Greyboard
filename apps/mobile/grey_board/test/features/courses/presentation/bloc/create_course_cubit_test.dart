import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_input.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_result.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_course_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/create_course_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/create_course_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

void main() {
  late _MockCourseRepository repository;
  late CreateCourseUseCase useCase;

  setUpAll(() {
    registerFallbackValue(const CreateCourseInput(courseName: 'Sample'));
  });

  setUp(() {
    repository = _MockCourseRepository();
    useCase = CreateCourseUseCase(repository);
  });

  blocTest<CreateCourseCubit, CreateCourseState>(
    'emits createdResult on successful course creation',
    build: () {
      when(() => repository.createCourse(any())).thenAnswer(
        (_) async => const Right(
          CreateCourseResult(
            courseId: 'c10',
            courseName: 'AI 101',
            generatedCode: 'AI101XYZ',
          ),
        ),
      );
      return CreateCourseCubit(createCourseUseCase: useCase);
    },
    act: (cubit) => cubit.submit(const CreateCourseInput(courseName: 'AI 101')),
    expect: () => [
      isA<CreateCourseState>().having(
        (s) => s.isSubmitting,
        'submitting',
        true,
      ),
      isA<CreateCourseState>()
          .having((s) => s.isSubmitting, 'submitting', false)
          .having(
            (s) => s.createdResult?.generatedCode,
            'generatedCode',
            'AI101XYZ',
          ),
    ],
  );

  blocTest<CreateCourseCubit, CreateCourseState>(
    'exposes Step-1 fieldErrors and detects Step-1 jump-back keys',
    build: () {
      when(() => repository.createCourse(any())).thenAnswer(
        (_) async => const Left(
          ValidationFailure(
            'Validation failed',
            fieldErrors: {
              'CourseName': ['Course name already exists.'],
            },
          ),
        ),
      );
      return CreateCourseCubit(createCourseUseCase: useCase);
    },
    act: (cubit) => cubit.submit(const CreateCourseInput(courseName: 'Dup')),
    verify: (cubit) {
      expect(
        cubit.state.firstFieldError('courseName'),
        equals('Course name already exists.'),
      );
      expect(
        CreateCourseCubit.hasStep1FieldError(cubit.state.fieldErrors),
        isTrue,
      );
    },
  );
}
