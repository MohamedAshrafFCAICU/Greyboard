import 'package:equatable/equatable.dart';

import 'course_summary.dart';

/// Pure-Dart synchronous cache snapshot for 0ms BLoC state seeding.
class CourseCacheSnapshot extends Equatable {
  final List<CourseSummary> items;
  final bool isHydrated;

  const CourseCacheSnapshot({required this.items, required this.isHydrated});

  @override
  List<Object?> get props => [items, isHydrated];
}
