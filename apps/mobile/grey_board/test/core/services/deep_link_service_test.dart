import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/deep_link_service.dart';

void main() {
  group('DeepLinkService', () {
    test(
      'translates https and greyboard:// links and ignores OAuth callbacks',
      () {
        expect(
          DeepLinkService.toAppRoute(
            Uri.parse('https://greyboard.com/confirm-email?code=abc123'),
          ),
          equals('/confirm-email?code=abc123'),
        );
        expect(
          DeepLinkService.toAppRoute(
            Uri.parse('greyboard://reset-password?code=rst999'),
          ),
          equals('/reset-password?code=rst999'),
        );
        expect(
          DeepLinkService.toAppRoute(
            Uri.parse('https://greyboard.com/confirm-email-change?code=chg1'),
          ),
          equals('/confirm-email-change?code=chg1'),
        );
        // Must ignore flutter_web_auth_2 OAuth callbacks
        expect(
          DeepLinkService.toAppRoute(
            Uri.parse('com.fcai.greyboard://auth?code=ms-code&state=s'),
          ),
          isNull,
        );
      },
    );

    test('buffers initial link until markReadyAndFlushPending and deduplicates within 1500ms', () {
      final navigated = <String>[];
      final service = DeepLinkService(onNavigate: navigated.add);

      service.handleUriForTest(
        Uri.parse('https://greyboard.com/confirm-email?code=xyz'),
      );
      expect(navigated, isEmpty);

      service.markReadyAndFlushPending();
      expect(navigated, equals(['/confirm-email?code=xyz']));

      // Duplicate link immediately afterwards is deduplicated.
      service.handleUriForTest(
        Uri.parse('https://greyboard.com/confirm-email?code=xyz'),
      );
      expect(navigated, equals(['/confirm-email?code=xyz']));
    });
  });
}
