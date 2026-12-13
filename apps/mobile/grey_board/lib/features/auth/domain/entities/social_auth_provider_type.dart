/// External SSO providers matching backend `ExternalAuthProvider` enum.
enum SocialAuthProviderType {
  microsoft(1),
  google(2);

  final int apiValue;

  const SocialAuthProviderType(this.apiValue);
}
