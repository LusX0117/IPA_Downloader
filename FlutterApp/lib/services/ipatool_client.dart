import 'dart:convert';
import 'dart:io';

import '../models/account_info.dart';
import '../models/store_app.dart';
import '../models/version_option.dart';
import 'process_runner.dart';
import 'system_proxy.dart';

class IpatoolClient {
  final String executable;
  final ProcessRunner _runner;
  final SystemProxy _systemProxy;

  const IpatoolClient({
    required this.executable,
    ProcessRunner? runner,
    SystemProxy? systemProxy,
  })  : _runner = runner ?? const ProcessRunner(),
        _systemProxy = systemProxy ?? const SystemProxy();

  Future<CommandResult> run(
    List<String> arguments, {
    Duration? timeout,
    String? home,
    String? passphrase,
    void Function(ProcessHandle process)? onStart,
  }) async {
    final environment = await _systemProxy.environment();
    if (home != null && home.isNotEmpty) {
      // macOS/Linux 用 HOME，Windows 上部分库用 USERPROFILE，两者都指向账号目录。
      environment['HOME'] = home;
      environment['USERPROFILE'] = home;
    }
    final args = <String>[
      if (passphrase != null && passphrase.isNotEmpty) ...['--keychain-passphrase', passphrase],
      ...arguments,
    ];
    return _runner.run(
      executable: executable,
      arguments: args,
      environment: environment,
      timeout: timeout,
      onStart: onStart == null ? null : (process) => onStart(ProcessHandle(process)),
    );
  }

  Future<CommandResult> authInfo({String? home, String? passphrase}) {
    return run(
      ['auth', 'info', '--format', 'json'],
      timeout: const Duration(seconds: 30),
      home: home,
      passphrase: passphrase,
    );
  }

  /// 首轮登录失败时判断是否只是缺少双重认证验证码。
  static bool needsTwoFactor(CommandResult result) {
    final text = '${result.stdout}\n${result.stderr}'.toLowerCase();
    return text.contains('two-factor') ||
        text.contains('two factor') ||
        text.contains('2fa') ||
        text.contains('verification code') ||
        text.contains('second factor') ||
        text.contains('验证码');
  }

  Future<CommandResult> login({
    required String email,
    required String password,
    required String code,
    required String passphrase,
    String? home,
  }) {
    final args = <String>[
      'auth',
      'login',
      '-e',
      email,
      '-p',
      password,
    ];
    if (code.isNotEmpty) args.addAll(['-a', code]);
    args.addAll(['--non-interactive', '--format', 'json']);
    return run(
      args,
      timeout: const Duration(seconds: 120),
      home: home,
      passphrase: passphrase,
    );
  }

  Future<CommandResult> logout({String? home, String? passphrase}) {
    return run(
      ['auth', 'revoke', '--non-interactive'],
      timeout: const Duration(seconds: 60),
      home: home,
      passphrase: passphrase,
    );
  }

  Future<CommandResult> search(String term, {int limit = 20, String? home, String? passphrase}) {
    return run(
      ['search', term, '-l', '$limit', '--format', 'json', '--non-interactive'],
      timeout: const Duration(seconds: 90),
      home: home,
      passphrase: passphrase,
    );
  }

  Future<CommandResult> listVersions(int appId, {String? home, String? passphrase}) {
    return run(
      ['list-versions', '-i', '$appId', '--purchase', '--format', 'json'],
      timeout: const Duration(seconds: 90),
      home: home,
      passphrase: passphrase,
    );
  }

  Future<CommandResult> versionMetadata({
    required int appId,
    required String externalVersionId,
    String? home,
    String? passphrase,
  }) {
    return run(
      [
        'get-version-metadata',
        '-i',
        '$appId',
        '--external-version-id',
        externalVersionId,
        '--format',
        'json',
      ],
      timeout: const Duration(seconds: 45),
      home: home,
      passphrase: passphrase,
    );
  }

  Future<CommandResult> download({
    required int appId,
    VersionOption? version,
    required String outputPath,
    String? home,
    String? passphrase,
    void Function(ProcessHandle process)? onStart,
  }) {
    final args = <String>['download', '-i', '$appId', '-o', outputPath];
    if (version != null) {
      args.addAll(['--external-version-id', version.externalVersionId]);
    } else {
      args.add('--purchase');
    }
    return run(
      args,
      timeout: const Duration(minutes: 30),
      home: home,
      passphrase: passphrase,
      onStart: onStart,
    );
  }

  T? decodeMap<T>(
    CommandResult result,
    T Function(Map<String, dynamic> json) factory,
  ) {
    if (result.exitCode != 0) return null;
    try {
      final decoded = jsonDecode(result.stdout) as Map<String, dynamic>;
      return factory(decoded);
    } catch (_) {
      return null;
    }
  }

  String errorMessage(CommandResult? result) {
    if (result == null) return '未知错误';
    try {
      final decoded = jsonDecode(result.stdout) as Map<String, dynamic>;
      final detail = decoded['error'] as String?;
      if (detail != null && detail.isNotEmpty) return detail;
    } catch (_) {}
    final stderr = result.stderr.trim();
    if (stderr.isNotEmpty) return stderr;
    final stdout = result.stdout.trim();
    if (stdout.isNotEmpty) return stdout;
    return '退出码 ${result.exitCode}';
  }
}

class ProcessHandle {
  final Process _process;

  const ProcessHandle(this._process);

  void kill() {
    try {
      _process.kill();
    } catch (_) {
      // 进程可能已退出。
    }
  }
}
