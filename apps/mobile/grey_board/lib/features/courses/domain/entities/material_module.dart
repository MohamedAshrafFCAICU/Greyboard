import 'package:equatable/equatable.dart';

import 'course_material.dart';

/// Pure-Dart domain entity representing a course content module and its ordered
/// list of [CourseMaterial] items (`MaterialModuleWithContentResponse`).
class MaterialModule extends Equatable {
  final String moduleId;
  final String courseId;
  final String name;
  final String? description;
  final int orderIndex;
  final DateTime createdOn;
  final List<CourseMaterial> materials;

  const MaterialModule({
    required this.moduleId,
    required this.courseId,
    required this.name,
    this.description,
    required this.orderIndex,
    required this.createdOn,
    this.materials = const <CourseMaterial>[],
  });

  MaterialModule copyWith({
    String? moduleId,
    String? courseId,
    String? name,
    String? description,
    bool clearDescription = false,
    int? orderIndex,
    DateTime? createdOn,
    List<CourseMaterial>? materials,
  }) {
    return MaterialModule(
      moduleId: moduleId ?? this.moduleId,
      courseId: courseId ?? this.courseId,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      orderIndex: orderIndex ?? this.orderIndex,
      createdOn: createdOn ?? this.createdOn,
      materials: materials ?? this.materials,
    );
  }

  @override
  List<Object?> get props => [
    moduleId,
    courseId,
    name,
    description,
    orderIndex,
    createdOn,
    materials,
  ];
}
