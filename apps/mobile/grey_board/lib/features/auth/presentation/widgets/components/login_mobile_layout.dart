import 'package:material_ui/material_ui.dart';

/// Mobile (`< 600px`) layout for the login screen, constraining form width on
/// wider phones and keeping edge-free vertical rhythm.
class LoginMobileLayout extends StatelessWidget {
  final Widget formContent;

  const LoginMobileLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: formContent,
      ),
    );
  }
}
