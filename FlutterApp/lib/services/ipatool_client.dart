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
    void Function(int percent)? onProgress,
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
    // ipatool 在非 TTY 下把进度以 PROGRESS:<整数> 写到 stderr，可能是分块到达的。
    final parser = _ProgressStreamParser(onProgress);
    return _runner.run(
      executable: executable,
      arguments: args,
      environment: environment,
      timeout: timeout,
      onStart: onStart == null ? null : (process) => onStart(ProcessHandle(process)),
      onStderrChunk: onProgress == null ? null : parser.feed,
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
    void Function(int percent)? onProgress,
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
      onProgress: onProgress,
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

/// 从流式 stderr 中增量解析 `PROGRESS:<整数>`（ipatool 在非 TTY 下的进度输出）。
/// stderr 按块到达，进度 token 可能被截断，故跨块缓冲累积后解析。
class _ProgressStreamParser {
  final void Function(int percent)? _onProgress;
  String _buffer = '';
  int _lastValue = -1;

  _ProgressStreamParser(this._onProgress);

  void feed(String chunk) {
    _buffer += chunk;
    const marker = 'PROGRESS:';
    var searchFrom = 0;
    var keepFrom = 0;
    while (true) {
      final idx = _buffer.indexOf(marker, searchFrom);
      if (idx < 0) break;
      var cursor = idx + marker.length;
      while (cursor < _buffer.length &&
          _buffer.codeUnitAt(cursor) >= 48 && _buffer.codeUnitAt(cursor) <= 57) {
        cursor++;
      }
      // 数字后须跟非数字字符才算完整；顶到末尾可能未结束，留待下一块拼接。
      if (cursor > idx + marker.length && cursor < _buffer.length) {
        final value = int.tryParse(_buffer.substring(idx + marker.length, cursor));
        if (value != null) _emit(value);
        keepFrom = cursor;
        searchFrom = cursor;
      } else {
        keepFrom = idx;
        break;
      }
    }
    // 丢弃已完整消费的前缀，只保留可能未完整 token 的尾部。
    _buffer = _buffer.substring(keepFrom);
    if (_buffer.length > 40) {
      _buffer = _buffer.substring(_buffer.length - 40);
    }
  }

  void _emit(int value) {
    final clamped = value.clamp(0, 100);
    if (clamped == _lastValue) return;
    _lastValue = clamped;
    _onProgress?.call(clamped);
  }
}
