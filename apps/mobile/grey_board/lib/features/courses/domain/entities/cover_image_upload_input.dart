import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Pure-Dart representation of a selected course cover image passed across the
/// Presentation -> Domain -> Data boundary without coupling Domain to `XFile`.
class CoverImageUploadInput extends Equatable {
  final String filePath;
  final String fileName;
  final Uint8List? bytes;

  const CoverImageUploadInput({
    required this.filePath,
    required this.fileName,
    this.bytes,
  });

  @override
  List<Object?> get props => [filePath, fileName, bytes];
}
