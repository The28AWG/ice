/// Простой логгер для примера (вместо print).
abstract interface class DemoLogger {
  void info(String message);
  void error(String message);
}

final class ConsoleDemoLogger implements DemoLogger {
  const ConsoleDemoLogger(this.prefix);

  final String prefix;

  @override
  void info(String message) => _write('INFO', message);

  @override
  void error(String message) => _write('ERROR', message);

  void _write(String level, String message) {
    // ignore: avoid_print -- demo CLI output to stdout
    print('[$prefix] $level: $message');
  }
}
