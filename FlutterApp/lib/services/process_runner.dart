import 'dart:async';
import 'dart:convert';
import 'dart:io';

class CommandResult {
  final String stdout;
  final String stderr;
  final int exitCode;

  const CommandResult({
    required this.stdout,
    required this.stderr,
    required this.exitCode,
  });
}

class ProcessRunner {
  const ProcessRunner();

  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    Map<String, String>? environment,
    Duration? timeout,
    void Function(Process process)? onStart,
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      environment: environment,
      includeParentEnvironment: true,
    );
    onStart?.call(process);

    final stdoutFuture = process.stdout.transform(utf8.decoder).join();
    final stderrFuture = process.stderr.transform(utf8.decoder).join();

    final int exitCode;
    if (timeout == null) {
      exitCode = await process.exitCode;
    } else {
      exitCode = await process.exitCode.timeout(timeout, onTimeout: () {
        process.kill();
        return 124;
      });
    }

    final stdout = await stdoutFuture;
    final stderr = await stderrFuture;
    return CommandResult(
      stdout: stdout,
      stderr: stderr,
      exitCode: exitCode,
    );
  }
}
