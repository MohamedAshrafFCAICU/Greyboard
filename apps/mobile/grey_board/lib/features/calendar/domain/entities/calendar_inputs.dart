import 'package:equatable/equatable.dart';

class CreatePersonalEventInput extends Equatable {
  final String title;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String? colorHex;
  final bool isRecurring;
  final DateTime? recurrenceEndDate;

  const CreatePersonalEventInput({
    required this.title,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    this.colorHex,
    this.isRecurring = false,
    this.recurrenceEndDate,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    startDateTime,
    endDateTime,
    colorHex,
    isRecurring,
    recurrenceEndDate,
  ];
}

class UpdatePersonalEventInput extends Equatable {
  final String eventId;
  final String title;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String? colorHex;
  final bool updateAllInGroup;
  final String? recurrenceGroupId;

  const UpdatePersonalEventInput({
    required this.eventId,
    required this.title,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    this.colorHex,
    this.updateAllInGroup = false,
    this.recurrenceGroupId,
  });

  @override
  List<Object?> get props => [
    eventId,
    title,
    description,
    startDateTime,
    endDateTime,
    colorHex,
    updateAllInGroup,
    recurrenceGroupId,
  ];
}

class DeletePersonalEventInput extends Equatable {
  final String eventId;
  final bool deleteAll;
  final String? recurrenceGroupId;

  const DeletePersonalEventInput({
    required this.eventId,
    this.deleteAll = false,
    this.recurrenceGroupId,
  });

  @override
  List<Object?> get props => [eventId, deleteAll, recurrenceGroupId];
}
