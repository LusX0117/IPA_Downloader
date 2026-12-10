import 'dart:convert';
import 'dart:io';

import '../models/account_info.dart';
import '../models/store_app.dart';
import '../models/version_option.dart';
import 'process_runner.dart';
import 'secure_store.dart';
import 'system_proxy.dart';

class IpatoolClient {
  final String executable;
  final ProcessRunner _runner;
  final SecureStore _secureStore;
  final SystemProxy _systemProxy;

  const IpatoolClient({
    required this.executable,
    ProcessRunner? runner,
    SecureStore? secureStore,
    SystemProxy? systemProxy,
  })  : _runner = runner ?? const ProcessRunner(),
        _secureStore = secureStore ?? const SecureStore(),
        _systemProxy = systemProxy ?? const SystemProxy();

  Future<List<String>> get _keychainArguments async {
    final passphrase = await _secureStore.load();
    if (passphrase == null || passphrase.isEmpty) return const [];
    return ['--keychain-passphrase', passphrase];
  }

  Future<CommandResult> run(
    List<String> arguments, {
    Duration? timeout,
    void Function(ProcessHandle process)? onStart,
  }) async {
    final prefix = await _keychainArguments;
    final environment = await _systemProxy.environment();
    return _runner.run(
      executable: executable,
      arguments: [...prefix, ...arguments],
      environment: environment,
      timeout: timeout,
      onStart: onStart == null ? null : (process) => onStart(ProcessHandle(process)),
    );
  }

  T? decodeMap<T>(
    CommandResult result,
    T Function(Map<String, dynamic> json) factory,
  ) {
    if (result.exitCode != 0) return null;
    try {
      final decoded = jsonDecode(result.stdout);
      if (decoded is Map<String, dynamic>) return factory(decoded);
    } catch (_) {
      return null;
    }
    return null;
  }

  String errorMessage(CommandResult? result) {
    if (result == null) return '未知错误';
    try {
      final decoded = jsonDecode(result.stdout);
      if (decoded is Map<String, dynamic>) {
        final error = IpatoolErrorResponse.fromJson(decoded).error;
        if (error != null && error.isNotEmpty) return error;
      }
    } catch (_) {
      // stdout 不是 JSON 时继续看下方的 stderr/stdout。
    }
    final stderr = result.stderr.trim();
    if (stderr.isNotEmpty) return stderr;
    final stdout = result.stdout.trim();
    if (stdout.isNotEmpty) return stdout;
    return '退出码 ${result.exitCode}';
  }

  Future<CommandResult> authInfo() {
    return run(
      ['auth', 'info', '--format', 'json'],
      timeout: const Duration(seconds: 30),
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
    if (passphrase.isNotEmpty) {
      args.addAll(['--keychain-passphrase', passphrase]);
    }
    return run(args, timeout: const Duration(seconds: 120));
  }

  Future<CommandResult> logout() {
    return run(
      ['auth', 'revoke', '--non-interactive'],
      timeout: const Duration(seconds: 60),
    );
  }

  Future<CommandResult> search(String term, {int limit = 20}) {
    return run(
      ['search', term, '-l', '$limit', '--format', 'json', '--non-interactive'],
      timeout: const Duration(seconds: 90),
    );
  }

  Future<CommandResult> listVersions(int appId) {
    return run(
      ['list-versions', '-i', '$appId', '--purchase', '--format', 'json'],
      timeout: const Duration(seconds: 90),
    );
  }

  Future<CommandResult> versionMetadata({
    required int appId,
    required String externalVersionId,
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
    );
  }

  Future<CommandResult> download({
    required int appId,
    VersionOption? version,
    required String outputPath,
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
      onStart: onStart,
    );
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
