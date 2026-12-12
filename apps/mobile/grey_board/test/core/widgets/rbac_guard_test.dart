import 'package:grey_board/core/widgets/rbac_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

enum _TestRole { viewer, editor, admin }

void main() {
  group('RbacGuard', () {
    testWidgets('renders child when role is allowed and authenticated', (
      tester,
    ) async {
      await tester.pumpApp(
        const RbacGuard<_TestRole>(
          currentRole: _TestRole.admin,
          allowedRoles: [_TestRole.admin, _TestRole.editor],
          child: Text('Admin Panel'),
        ),
      );

      expect(find.text('Admin Panel'), findsOneWidget);
    });

    testWidgets(
      'renders fallback when role is not allowed or unauthenticated',
      (tester) async {
        await tester.pumpApp(
          const RbacGuard<_TestRole>(
            currentRole: _TestRole.viewer,
            allowedRoles: [_TestRole.admin],
            fallback: Text('Denied'),
            child: Text('Admin Panel'),
          ),
        );

        expect(find.text('Admin Panel'), findsNothing);
        expect(find.text('Denied'), findsOneWidget);
      },
    );

    test('normalizePath defeats path-traversal and duplicate slashes', () {
      expect(RbacGuard.normalizePath('/admin/../home'), equals('/home'));
      expect(RbacGuard.normalizePath('//settings///'), equals('/settings'));
      expect(RbacGuard.normalizePath('/admin/%2e%2e/home'), equals('/home'));
      expect(RbacGuard.normalizePath('/home?tab=1#top'), equals('/home'));
      expect(RbacGuard.normalizePath(''), equals('/'));
    });
  });
}
