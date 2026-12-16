import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/calendar_event.dart';
import '../repositories/i_calendar_repository.dart';

class GetAggregatedCalendarUseCase {
  final ICalendarRepository repository;

  const GetAggregatedCalendarUseCase(this.repository);

  Future<Either<Failure, List<CalendarEvent>>> call({
    bool forceRefresh = false,
  }) => repository.getAggregatedEvents(forceRefresh: forceRefresh);
}
