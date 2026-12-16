import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/data/models/course_gradebook_model.dart';
import 'package:grey_board/features/courses/domain/entities/course_gradebook.dart';

void main() {
  group('CourseGradebookBundleModel', () {
    test(
      'parses remote JSON with defensive numeric types and sorts by orderIndex',
      () {
        final model = CourseGradebookBundleModel.fromRemoteJson(
          {
            'totalMaxPoints': '150.5',
            'gradeItems': [
              {
                'gradeItemId': 'gi2',
                'name': 'Midterm',
                'totalPoints': '100',
                'orderIndex': 2,
                'type': 'External',
              },
              {
                'gradeItemId': 'gi1',
                'name': 'Quiz 1',
                'totalPoints': 20,
                'orderIndex': 0,
                'type': 'Quiz',
                'quizId': 'q1',
              },
              {
                'gradeItemId': 'gi3',
                'name': 'HW 1',
                'totalPoints': 30.5,
                'orderIndex': 1,
                'type': 'Assignment',
                'assignmentId': 'a1',
              },
            ],
            'students': [
              {
                'studentUserId': 'u1',
                'studentIdInCourse': 'S001',
                'fullName': 'Salma Hassan',
                'grades': {'gi1': 18, 'gi2': '88.5'},
                'totalScore': 106.5,
                'totalPercentage': 70.76,
              },
              {
                'studentUserId': 'u2',
                'studentIdInCourse': 'S002',
                'fullName': 'Omar Ali',
                'grades': <String, dynamic>{},
                'totalScore': 0,
                'totalPercentage': 0,
              },
            ],
          },
          courseId: 'c1',
          isStudentView: false,
          currentUserId: 'inst1',
        );

        expect(model.totalMaxPoints, 150.5);
        expect(
          model.gradeItems.map((e) => e.gradeItemId).toList(),
          equals(['gi1', 'gi3', 'gi2']),
        );
        expect(model.gradeItems[0].type, GradeItemType.quiz);
        expect(model.gradeItems[1].type, GradeItemType.assignment);
        expect(model.gradeItems[2].type, GradeItemType.external);
        expect(model.students, hasLength(2));
        expect(model.students.first.grades['gi2'], 88.5);
      },
    );

    test(
      'filters students strictly to currentUserId when isStudentView is true',
      () {
        final model = CourseGradebookBundleModel.fromRemoteJson(
          {
            'totalMaxPoints': 20,
            'gradeItems': [
              {
                'gradeItemId': 'gi1',
                'name': 'Att 1',
                'totalPoints': 20,
                'orderIndex': 0,
                'type': 'Attendance',
                'attendanceId': 'att1',
              },
            ],
            'students': [
              {
                'studentUserId': 'OTHER-USER',
                'studentIdInCourse': 'S001',
                'fullName': 'Other Student',
                'grades': {'gi1': 15},
                'totalScore': 15,
                'totalPercentage': 75,
              },
              {
                'studentUserId': 'U1',
                'studentIdInCourse': 'S002',
                'fullName': 'Me Student',
                'grades': {'gi1': 20},
                'totalScore': 20,
                'totalPercentage': 100,
              },
            ],
          },
          courseId: 'c1',
          isStudentView: true,
          currentUserId: ' u1 ',
        );

        expect(model.students, hasLength(1));
        expect(model.students.single.studentUserId, 'U1');
        expect(model.students.single.grades['gi1'], 20.0);
      },
    );

    test('round-trips toLocalJson with _schemaVersion 1 and rejects mismatched schema', () {
      const entity = CourseGradebookSnapshot(
        courseId: 'c1',
        isStudentView: false,
        totalMaxPoints: 50,
        gradeItems: [
          GradeItem(
            gradeItemId: 'gi1',
            name: 'Lab 1',
            totalPoints: 50,
            orderIndex: 0,
            type: GradeItemType.external,
          ),
        ],
        students: [
          StudentGradeRow(
            studentUserId: 'u1',
            studentIdInCourse: 'S1',
            fullName: 'Nour Adel',
            grades: {'gi1': 45},
            totalScore: 45,
            totalPercentage: 90,
          ),
        ],
      );

      final json = CourseGradebookBundleModel.fromEntity(entity).toLocalJson();
      expect(json['_schemaVersion'], 1);

      final decoded = CourseGradebookBundleModel.fromLocalJson(
        json,
        fallbackCourseId: 'c1',
      );
      expect(decoded?.toEntity(), entity);

      final staleSchema = Map<String, dynamic>.from(json)
        ..['_schemaVersion'] = 99;
      expect(
        CourseGradebookBundleModel.fromLocalJson(
          staleSchema,
          fallbackCourseId: 'c1',
        ),
        isNull,
      );
    });
  });
}
