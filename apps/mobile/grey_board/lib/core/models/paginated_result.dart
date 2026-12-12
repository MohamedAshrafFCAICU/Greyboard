/// Defensively maps standardized `PaginatedResponse<T>` envelopes into client domain models.
class PaginatedResult<T> {
  final List<T> items;
  final int pageIndex;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;

  const PaginatedResult({
    required this.items,
    required this.pageIndex,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  factory PaginatedResult.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic itemJson) fromJsonT,
  ) {
    final rawItems =
        (json['items'] ?? json['Items'] ?? json['data'] ?? json['Data'])
            as List<dynamic>? ??
        const [];

    final parsedItems = rawItems.map((e) => fromJsonT(e)).toList();

    final pIndex =
        (json['pageIndex'] ??
                json['PageIndex'] ??
                json['pageNumber'] ??
                json['PageNumber'])
            as int? ??
        1;

    final pSize =
        (json['pageSize'] ?? json['PageSize']) as int? ?? parsedItems.length;
    final tCount =
        (json['totalCount'] ?? json['TotalCount']) as int? ??
        parsedItems.length;

    final calculatedPages = pSize > 0 ? (tCount / pSize).ceil() : 1;
    final tPages =
        (json['totalPages'] ?? json['TotalPages']) as int? ??
        (calculatedPages > 0 ? calculatedPages : 1);

    final hasPrev =
        (json['hasPreviousPage'] ?? json['HasPreviousPage']) as bool? ??
        (pIndex > 1);

    final hasNext =
        (json['hasNextPage'] ?? json['HasNextPage']) as bool? ??
        (pIndex < tPages);

    return PaginatedResult<T>(
      items: parsedItems,
      pageIndex: pIndex,
      pageSize: pSize,
      totalCount: tCount,
      totalPages: tPages,
      hasPreviousPage: hasPrev,
      hasNextPage: hasNext,
    );
  }

  factory PaginatedResult.empty() => const PaginatedResult(
    items: [],
    pageIndex: 1,
    pageSize: 10,
    totalCount: 0,
    totalPages: 0,
    hasPreviousPage: false,
    hasNextPage: false,
  );

  Map<String, dynamic> toJson(Map<String, dynamic> Function(T item) toJsonT) =>
      {
        'items': items.map(toJsonT).toList(),
        'pageIndex': pageIndex,
        'pageSize': pageSize,
        'totalCount': totalCount,
        'totalPages': totalPages,
        'hasPreviousPage': hasPreviousPage,
        'hasNextPage': hasNextPage,
      };

  PaginatedResult<T> copyWith({
    List<T>? items,
    int? pageIndex,
    int? pageSize,
    int? totalCount,
    int? totalPages,
    bool? hasPreviousPage,
    bool? hasNextPage,
  }) {
    return PaginatedResult<T>(
      items: items ?? this.items,
      pageIndex: pageIndex ?? this.pageIndex,
      pageSize: pageSize ?? this.pageSize,
      totalCount: totalCount ?? this.totalCount,
      totalPages: totalPages ?? this.totalPages,
      hasPreviousPage: hasPreviousPage ?? this.hasPreviousPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
    );
  }
}
