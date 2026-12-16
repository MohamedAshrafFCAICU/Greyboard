import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/calendar_inputs.dart';
import '../repositories/i_calendar_repository.dart';

class DeletePersonalEventUseCase {
  final ICalendarRepository repository;

  const DeletePersonalEventUseCase(this.repository);

  Future<Either<Failure, void>> call(DeletePersonalEventInput input) =>
      repository.deletePersonalEvent(input);
}
