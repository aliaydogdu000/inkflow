/// Which backend this build talks to.
///
/// Values arrive through `--dart-define`, so a single codebase and a single
/// bundle ID can point at either the dev or the prod Supabase project.
///
/// **Prod is the default on purpose.** A release build that forgot the flag
/// must never end up writing to the dev backend; the reverse mistake — a local
/// run hitting prod — is merely inconvenient and visible (see [isDev], which
/// drives the on-screen banner).
///
/// Day to day, pass a file rather than individual flags:
/// ```
/// flutter run   --dart-define-from-file=config/dev.json
/// flutter build ipa --dart-define-from-file=config/prod.json
/// ```
abstract final class AppConfig {
  static const String _prodUrl = 'https://qzchujgzsurrlgjwungd.supabase.co';
  static const String _prodPublishableKey =
      'sb_publishable_YFHkmAtvywJiQzwc0BikRw_6gUl8W_v';

  /// `dev` or `prod`.
  static const String environment =
      String.fromEnvironment('APP_ENV', defaultValue: 'prod');

  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: _prodUrl);

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: _prodPublishableKey,
  );

  static bool get isProd => environment == 'prod';
  static bool get isDev => !isProd;
}
