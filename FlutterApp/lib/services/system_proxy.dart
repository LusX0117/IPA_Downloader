import 'dart:io';

import 'process_runner.dart';

class SystemProxy {
  const SystemProxy();

  Future<String?> url() async {
    for (final key in const [
      'HTTPS_PROXY',
      'https_proxy',
      'HTTP_PROXY',
      'http_proxy',
    ]) {
      final value = Platform.environment[key];
      if (value != null && value.trim().isNotEmpty) {
        return _normalize(value.trim());
      }
    }
    if (Platform.isMacOS) return _macProxy();
    if (Platform.isWindows) return _windowsProxy();
    return null;
  }

  Future<Map<String, String>> environment() async {
    final env = <String, String>{...Platform.environment};
    final proxy = await url();
    if (proxy != null) {
      for (final key in const [
        'http_proxy',
        'https_proxy',
        'HTTP_PROXY',
        'HTTPS_PROXY',
      ]) {
        env[key] = proxy;
      }
    }
    return env;
  }

  Future<String?> _macProxy() async {
    final result = await const ProcessRunner().run(
      executable: '/usr/sbin/scutil',
      arguments: const ['--proxy'],
    );
    if (result.exitCode != 0) return null;

    final values = <String, String>{};
    for (final line in result.stdout.split('\n')) {
      final index = line.indexOf(':');
      if (index <= 0) continue;
      values[line.substring(0, index).trim()] = line.substring(index + 1).trim();
    }

    String? build(String enableKey, String hostKey, String portKey) {
      if (values[enableKey] != '1') return null;
      final host = values[hostKey];
      if (host == null || host.isEmpty) return null;
      final port = values[portKey];
      return _normalize('http://$host:${port ?? '1080'}');
    }

    return build('HTTPSEnable', 'HTTPSProxy', 'HTTPSPort') ??
        build('HTTPEnable', 'HTTPProxy', 'HTTPPort');
  }

  Future<String?> _windowsProxy() async {
    const hive = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings';
    final runner = const ProcessRunner();
    final enable = await runner.run(
      executable: 'reg',
      arguments: ['query', hive, '/v', 'ProxyEnable'],
    );
    if (enable.exitCode != 0) return null;
    final enableToken = _lastToken(enable.stdout);
    if (enableToken == null || enableToken == '0x0' || enableToken == '0') {
      return null;
    }

    final server = await runner.run(
      executable: 'reg',
      arguments: ['query', hive, '/v', 'ProxyServer'],
    );
    if (server.exitCode != 0) return null;
    final value = _lastToken(server.stdout);
    if (value == null || value.isEmpty) return null;
    if (value.contains('://')) return _normalize(value);
    return _normalize('http://$value');
  }

  String? _lastToken(String output) {
    for (final line in output.split('\n').reversed) {
      final parts = line.trim().split(RegExp(r'\s+'));
      if (parts.isNotEmpty && parts.first.isNotEmpty) return parts.last;
    }
    return null;
  }

  String _normalize(String value) {
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return 'http://$value';
  }
}
