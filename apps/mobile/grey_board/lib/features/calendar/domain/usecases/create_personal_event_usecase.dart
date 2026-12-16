import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/calendar_event.dart';
import '../entities/calendar_inputs.dart';
import '../repositories/i_calendar_repository.dart';

class CreatePersonalEventUseCase {
  final ICalendarRepository repository;

  const CreatePersonalEventUseCase(this.repository);

  Future<Either<Failure, List<CalendarEvent>>> call(
    CreatePersonalEventInput input,
  ) => repository.createPersonalEvent(input);
}
