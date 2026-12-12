/// Defensively parses standardized REST response envelopes (`ApiResponse<T>`).
///
/// Supports both camelCase and PascalCase serialization schemes:
/// - statusCode / StatusCode
/// - success / Success / succeeded / Succeeded / isSuccess
/// - message / Message
/// - data / Data
/// - errors / Errors
/// - traceId / TraceId
/// - timestamp / Timestamp
class ApiResponse<T> {
  final int statusCode;
  final bool isSuccess;
  final String? message;
  final T? data;
  final String? traceId;
  final DateTime timestamp;
  final dynamic errors;

  const ApiResponse({
    required this.statusCode,
    required this.isSuccess,
    this.message,
    this.data,
    this.traceId,
    required this.timestamp,
    this.errors,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic rawData) fromJsonT,
  ) {
    final status = (json['statusCode'] ?? json['StatusCode']) as int? ?? 200;

    // Check bool indicators
    final bool rawSuccess =
        (json['success'] ??
                json['Success'] ??
                json['succeeded'] ??
                json['Succeeded'] ??
                json['isSuccess'] ??
                json['IsSuccess'] ??
                (status >= 200 && status < 300))
            as bool? ??
        (status >= 200 && status < 300);

    final msg = (json['message'] ?? json['Message']) as String?;
    final trace = (json['traceId'] ?? json['TraceId']) as String?;

    final rawTimestamp = json['timestamp'] ?? json['Timestamp'];
    final time = rawTimestamp != null
        ? DateTime.tryParse(rawTimestamp.toString()) ?? DateTime.now()
        : DateTime.now();

    final rawData = json['data'] ?? json['Data'];
    T? parsedData;
    if (rawData != null) {
      try {
        parsedData = fromJsonT(rawData);
      } catch (_) {
        parsedData = null;
      }
    }

    final rawErr = json['errors'] ?? json['Errors'];

    return ApiResponse<T>(
      statusCode: status,
      isSuccess: rawSuccess,
      message: msg,
      data: parsedData,
      traceId: trace,
      timestamp: time,
      errors: rawErr,
    );
  }

  /// Extracts structured validation errors into `Map<String, List<String>>`.
  Map<String, List<String>>? extractValidationErrors() {
    if (errors == null) return null;

    final result = <String, List<String>>{};

    // Handle `List<ValidationError>` (each item has field/Field and message/Message)
    if (errors is List) {
      for (final item in errors as List) {
        if (item is Map) {
          final field = (item['field'] ?? item['Field'] ?? 'general')
              .toString();
          final msg = (item['message'] ?? item['Message'] ?? '').toString();
          if (msg.isNotEmpty) {
            result.putIfAbsent(field, () => []).add(msg);
          }
        } else if (item != null) {
          result.putIfAbsent('general', () => []).add(item.toString());
        }
      }
    } else if (errors is Map) {
      // Handle Dictionary<string, string[]> from FluentValidation / ProblemDetails
      (errors as Map).forEach((key, val) {
        final field = key.toString();
        if (val is List) {
          final msgs = val.map((e) => e.toString()).toList();
          result.putIfAbsent(field, () => []).addAll(msgs);
        } else if (val != null) {
          result.putIfAbsent(field, () => []).add(val.toString());
        }
      });
    }

    return result.isEmpty ? null : result;
  }
}
