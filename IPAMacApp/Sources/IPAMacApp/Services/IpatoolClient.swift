import Foundation

/// ipatool 命令行封装：统一参数拼装、执行环境、JSON 解码与错误信息提取。
struct IpatoolClient {
    let executable: URL

    private let runner: ProcessRunner

    init(executable: URL, runner: ProcessRunner = ProcessRunner()) {
        self.executable = executable
        self.runner = runner
    }

    /// 读取钥匙串口令；ipatool 用它加解密本地账号文件。
    private var keychainArguments: [String] {
        guard let passphrase = KeychainStore.load(), !passphrase.isEmpty else { return [] }
        return ["--keychain-passphrase", passphrase]
    }

    func run(_ arguments: [String], timeout: TimeInterval? = nil) async throws -> CommandResult {
        try await runner.run(
            keychainArguments + arguments,
            executable: executable,
            environment: SystemProxy.environment(),
            timeout: timeout
        )
    }

    func decode<T: Decodable>(_ type: T.Type, from result: CommandResult) -> T? {
        guard result.exitCode == 0, let data = result.stdout.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    /// ipatool 的错误可能出现在 stdout(JSON) 或 stderr，这里按优先级提取可读信息。
    func errorMessage(from result: CommandResult?) -> String {
        guard let result else { return "未知错误" }
        if let data = result.stdout.data(using: .utf8),
           let payload = try? JSONDecoder().decode(IpatoolErrorResponse.self, from: data),
           let message = payload.error, !message.isEmpty {
            return message
        }
        let stderr = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        if !stderr.isEmpty { return stderr }
        let stdout = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        if !stdout.isEmpty { return stdout }
        return "退出码 \(result.exitCode)"
    }

    // MARK: - 命令

    func authInfo() async throws -> CommandResult {
        try await run(["auth", "info", "--format", "json"], timeout: 30)
    }

    /// 首轮登录失败时判断是否只是缺少双重认证验证码。
    static func needsTwoFactor(_ result: CommandResult) -> Bool {
        let text = "\(result.stdout)\n\(result.stderr)".lowercased()
        return text.contains("two-factor") ||
            text.contains("two factor") ||
            text.contains("2fa") ||
            text.contains("verification code") ||
            text.contains("second factor") ||
            text.contains("验证码")
    }

    func login(email: String, password: String, code: String, passphrase: String) async throws -> CommandResult {
        var args = ["auth", "login", "-e", email, "-p", password]
        if !code.isEmpty { args += ["-a", code] }
        args += ["--non-interactive", "--format", "json"]
        if !passphrase.isEmpty { args += ["--keychain-passphrase", passphrase] }
        return try await run(args, timeout: 120)
    }

    func logout() async throws -> CommandResult {
        try await run(["auth", "revoke", "--non-interactive"], timeout: 60)
    }

    func search(_ term: String, limit: Int = 20) async throws -> CommandResult {
        try await run(["search", term, "-l", "\(limit)", "--format", "json", "--non-interactive"], timeout: 90)
    }

    func listVersions(appID: Int) async throws -> CommandResult {
        try await run(["list-versions", "-i", "\(appID)", "--purchase", "--format", "json"], timeout: 90)
    }

    func versionMetadata(appID: Int, externalVersionID: String) async throws -> CommandResult {
        try await run([
            "get-version-metadata",
            "-i", "\(appID)",
            "--external-version-id", externalVersionID,
            "--format", "json"
        ], timeout: 45)
    }

    func download(appID: Int, version: VersionOption?, output: URL) async throws -> CommandResult {
        var args = ["download", "-i", "\(appID)", "-o", output.path]
        if let version {
            args += ["--external-version-id", version.externalVersionID]
        } else {
            args += ["--purchase"]
        }
        return try await run(args, timeout: 1800)
    }
}
