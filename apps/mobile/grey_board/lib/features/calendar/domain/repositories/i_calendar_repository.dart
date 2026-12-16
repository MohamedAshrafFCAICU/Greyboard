import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/calendar_event.dart';
import '../entities/calendar_inputs.dart';

abstract class ICalendarRepository {
  CalendarCacheSnapshot? getCachedCalendarSync();

  Future<Either<Failure, List<CalendarEvent>>> getAggregatedEvents({
    bool forceRefresh = false,
  });

  Future<Either<Failure, List<CalendarEvent>>> createPersonalEvent(
    CreatePersonalEventInput input,
  );

  Future<Either<Failure, CalendarEvent>> updatePersonalEvent(
    UpdatePersonalEventInput input,
  );

  Future<Either<Failure, void>> deletePersonalEvent(
    DeletePersonalEventInput input,
  );

  Stream<List<CalendarEvent>> get calendarUpdates;

  void resetHydration();
}
