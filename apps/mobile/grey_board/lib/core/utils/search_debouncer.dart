import 'dart:async';

import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

/// Pure Dart debouncer for search queries.
///
/// Features:
/// - Cancels previous in-flight debounce timers on new input.
/// - Trims query strings automatically.
/// - Enforces minimum character length threshold before invoking callback.
/// - Deduplicates consecutive identical queries.
/// - Immediately emits empty query when cleared ("") for responsive UI reset.
/// - Immediate execution on explicit keyboard submit.
class SearchDebouncer {
  SearchDebouncer({
    this.debounceDuration = AppConstants.searchDebounceDuration,
    this.minLength = AppConstants.searchMinLength,
    this.immediateOnClear = true,
  });

  final Duration debounceDuration;
  final int minLength;
  final bool immediateOnClear;

  ValueChanged<String>? onSearch;
  Timer? _timer;
  String _lastDispatchedQuery = '';

  String get lastDispatchedQuery => _lastDispatchedQuery;
  bool get isDebouncing => _timer?.isActive ?? false;

  void add(String query) {
    if (onSearch != null) {
      onQueryChanged(query, onSearch!);
    }
  }

  void onQueryChanged(String query, ValueChanged<String> onSearch) {
    final wasDebouncing = _timer?.isActive ?? false;
    _timer?.cancel();
    _timer = null;
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      final shouldEmit = _lastDispatchedQuery.isNotEmpty || wasDebouncing;
      _lastDispatchedQuery = '';
      if (shouldEmit && immediateOnClear) {
        onSearch('');
      }
      return;
    }

    if (trimmed == _lastDispatchedQuery) {
      return;
    }

    if (trimmed.length < minLength) {
      return;
    }

    _timer = Timer(debounceDuration, () {
      _lastDispatchedQuery = trimmed;
      onSearch(trimmed);
    });
  }

  void submitImmediately(String query, ValueChanged<String> onSearch) {
    _timer?.cancel();
    _timer = null;
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      if (_lastDispatchedQuery.isNotEmpty) {
        _lastDispatchedQuery = '';
        onSearch('');
      }
      return;
    }

    if (trimmed == _lastDispatchedQuery) {
      return;
    }

    if (trimmed.length < minLength) {
      return;
    }

    _lastDispatchedQuery = trimmed;
    onSearch(trimmed);
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    _lastDispatchedQuery = '';
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
