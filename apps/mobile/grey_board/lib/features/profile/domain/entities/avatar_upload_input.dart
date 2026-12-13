import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Pure-Dart representation of a selected avatar photo passed across the
/// Presentation -> Domain -> Data boundary without coupling Domain to
/// `image_picker` or `cross_file`.
class AvatarUploadInput extends Equatable {
  final String filePath;
  final String fileName;
  final Uint8List? bytes;

  const AvatarUploadInput({
    required this.filePath,
    required this.fileName,
    this.bytes,
  });

  @override
  List<Object?> get props => [filePath, fileName, bytes];
}
