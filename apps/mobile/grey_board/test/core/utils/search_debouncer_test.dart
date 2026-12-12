import 'package:flutter_test/flutter_test.dart';

import 'package:grey_board/core/utils/search_debouncer.dart';

void main() {
  group('SearchDebouncer', () {
    late SearchDebouncer debouncer;

    setUp(() {
      debouncer = SearchDebouncer(
        debounceDuration: const Duration(milliseconds: 50),
        minLength: 2,
      );
    });

    tearDown(() {
      debouncer.dispose();
    });

    test('ignores query shorter than minLength (e.g. 1 char)', () async {
      String? result;
      debouncer.onSearch = (query) => result = query;

      debouncer.add('a');
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(result, isNull);
    });

    test('emits query meeting minLength after debounce duration', () async {
      String? result;
      debouncer.onSearch = (query) => result = query;

      debouncer.add('doctor');
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(result, equals('doctor'));
    });

    test('emits immediately on clear ("")', () async {
      final emissions = <String>[];
      debouncer.onSearch = (query) => emissions.add(query);

      debouncer.add('dentist');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(emissions, equals(['dentist']));

      // Clear immediately
      debouncer.add('');
      expect(emissions, equals(['dentist', '']));
    });

    test('deduplicates identical consecutive queries', () async {
      final emissions = <String>[];
      debouncer.onSearch = (query) => emissions.add(query);

      debouncer.add('teacher');
      await Future<void>.delayed(const Duration(milliseconds: 80));

      debouncer.add('teacher');
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(emissions.length, equals(1));
    });
  });
}
