import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/utils/media_url_resolver.dart';
import 'package:grey_board/core/widgets/app_user_avatar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child, {double devicePixelRatio = 2.0}) {
    return MediaQuery(
      data: MediaQueryData(devicePixelRatio: devicePixelRatio),
      child: MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(body: Center(child: child)),
      ),
    );
  }

  testWidgets('renders initials silhouette when pictureUrl is null', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const AppUserAvatar(initials: 'MA', diameter: 44)),
    );

    expect(find.text('MA'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('renders fallback profile icon when initials and url are empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const AppUserAvatar(initials: '   ', diameter: 44)),
    );

    expect(find.byIcon(AppIcons.profileFill), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('resolves relative pictureUrl with DPR-bounded cache size', (
    tester,
  ) async {
    const resolver = MediaUrlResolver();
    await tester.pumpWidget(
      wrap(
        const AppUserAvatar(
          initials: 'JD',
          pictureUrl: '/uploads/profile-pictures/avatar 1.png',
          diameter: 40,
          mediaUrlResolver: resolver,
        ),
        devicePixelRatio: 2.0,
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final resized = image.image as ResizeImage;
    final provider = resized.imageProvider as NetworkImage;
    expect(provider.url, contains('/uploads/profile-pictures/avatar%201.png'));
    expect(resized.width, 80);
    expect(resized.height, 80);
    expect(image.width, 40);
    expect(image.height, 40);

    // Trigger errorBuilder gracefully when network isn't mocked.
    await tester.pump();
  });
}
