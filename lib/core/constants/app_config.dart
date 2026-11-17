/// Build-time configuration.
///
/// Override at build/run time, e.g.:
///   flutter run --dart-define=API_URL=https://api.example.com/api/v1
///
/// Defaults: Android emulator reaches the host machine at 10.0.2.2.
class AppConfig {
  AppConfig._();

  static const String apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:4000/api/v1',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Shown on the emergency notice — national emergency number in Bangladesh.
  static const String emergencyNumber = '999';
  static const String healthHotline = '16263';
}
