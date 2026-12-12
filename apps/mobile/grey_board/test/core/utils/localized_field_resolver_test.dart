import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/utils/localized_field_resolver.dart';

void main() {
  group('LocalizedFieldResolver', () {
    test(
      'returns Arabic column (*Ar, *_ar, *Arabic) when isArabic is true',
      () {
        expect(
          LocalizedFieldResolver.resolve(
            {'title': 'Algorithms', 'titleAr': 'الخوارزميات'},
            'title',
            isArabic: true,
          ),
          equals('الخوارزميات'),
        );
        expect(
          LocalizedFieldResolver.resolve(
            {'title': 'Algorithms', 'title_ar': 'هياكل البيانات'},
            'title',
            isArabic: true,
          ),
          equals('هياكل البيانات'),
        );
        expect(
          LocalizedFieldResolver.resolve(
            {'Title': 'Algorithms', 'TitleArabic': 'البرمجة'},
            'title',
            isArabic: true,
          ),
          equals('البرمجة'),
        );
      },
    );

    test('supports nested map {en, ar} columns cleanly', () {
      final json = {
        'title': {'en': 'Databases', 'ar': 'قواعد البيانات'},
      };
      expect(
        LocalizedFieldResolver.resolve(json, 'title', isArabic: true),
        equals('قواعد البيانات'),
      );
      expect(
        LocalizedFieldResolver.resolve(json, 'title', isArabic: false),
        equals('Databases'),
      );
    });

    test('falls back seamlessly to default field or fallback without throwing when Arabic column is missing or blank', () {
      expect(
        LocalizedFieldResolver.resolve(
          {'title': 'Software Engineering', 'titleAr': '   '},
          'title',
          isArabic: true,
        ),
        equals('Software Engineering'),
      );
      expect(
        LocalizedFieldResolver.resolve(
          {'Name': 'CS101'},
          'name',
          isArabic: true,
        ),
        equals('CS101'),
      );
      expect(
        LocalizedFieldResolver.resolve(
          <String, dynamic>{},
          'title',
          isArabic: true,
          fallback: 'Untitled',
        ),
        equals('Untitled'),
      );
    });
  });
}
