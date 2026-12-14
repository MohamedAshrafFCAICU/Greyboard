import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/optional/remote_endpoint_service.dart';
import 'package:grey_board/core/utils/media_url_resolver.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteEndpointService extends Mock
    implements RemoteEndpointService {}

void main() {
  group('MediaUrlResolver', () {
    test('resolves relative /uploads/... path against RemoteEndpointService activeBaseUrl', () {
      final endpointService = _MockRemoteEndpointService();
      when(() => endpointService.activeBaseUrl)
          .thenReturn('https://cdn.greyboard.app/api/');

      final resolver = MediaUrlResolver(remoteEndpointService: endpointService);

      expect(
        resolver.resolve('/uploads/profile-pictures/u1/avatar.png'),
        equals(
          'https://cdn.greyboard.app/uploads/profile-pictures/u1/avatar.png',
        ),
      );
      expect(
        resolver.resolve('uploads/profile-pictures/u1/avatar.png'),
        equals(
          'https://cdn.greyboard.app/uploads/profile-pictures/u1/avatar.png',
        ),
      );
    });

    test('preserves absolute http/https URLs and appends cache-busting query token safely', () {
      const resolver = MediaUrlResolver();

      expect(
        resolver.resolve(
          'https://storage.greyboard.app/pic.jpg',
          cacheBustVersion: '12345',
        ),
        equals('https://storage.greyboard.app/pic.jpg?v=12345'),
      );
      expect(
        resolver.resolve(
          'http://10.0.2.2:5112/uploads/pic.jpg?size=lg',
          cacheBustVersion: '999',
        ),
        equals('http://10.0.2.2:5112/uploads/pic.jpg?size=lg&v=999'),
      );
    });

    test('returns null for null or blank paths', () {
      const resolver = MediaUrlResolver();
      expect(resolver.resolve(null), isNull);
      expect(resolver.resolve('   '), isNull);
    });

    test('percent-encodes spaces in course default cover paths without double-encoding', () {
      final endpointService = _MockRemoteEndpointService();
      when(() => endpointService.activeBaseUrl)
          .thenReturn('https://cdn.greyboard.app/api');

      final resolver = MediaUrlResolver(remoteEndpointService: endpointService);

      expect(
        resolver.resolve('/uploads/courses/Default Covers/Default Image1.png'),
        equals(
          'https://cdn.greyboard.app/uploads/courses/Default%20Covers/Default%20Image1.png',
        ),
      );
      expect(
        resolver.resolve(
          'https://cdn.greyboard.app/uploads/courses/Default%20Covers/Default%20Image1.png?size=sm',
          cacheBustVersion: '2',
        ),
        equals(
          'https://cdn.greyboard.app/uploads/courses/Default%20Covers/Default%20Image1.png?size=sm&v=2',
        ),
      );
    });
  });
}
