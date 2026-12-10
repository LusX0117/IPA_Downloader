import Foundation

extension AppState {
    func checkAuth() async {
        guard let client else {
            account = nil
            isCheckingAuth = false
            errorMessage = Self.missingEngineMessage
            return
        }
        isCheckingAuth = true
        defer { isCheckingAuth = false }

        let result = try? await client.authInfo()
        if let info = result.flatMap({ client.decode(AccountInfo.self, from: $0) }), info.success {
            account = info
        } else {
            account = nil
        }
    }

    /// 第一轮不传验证码；ipatool 报告需要双重认证时再单独弹窗询问。
    func login(email: String, password: String, passphrase: String, remember: Bool) async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            errorMessage = "请填写邮箱和密码。"
            return
        }
        pendingEmail = trimmedEmail
        pendingPassword = password
        pendingPassphrase = passphrase
        pendingRemember = remember
        await performLogin(code: "")
    }

    func submitTwoFactor(code: String) async {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "请输入双重认证验证码。"
            return
        }
        await performLogin(code: trimmed)
    }

    func cancelTwoFactor() {
        twoFactorRequired = false
        errorMessage = nil
        clearPendingCredentials()
    }

    private func clearPendingCredentials() {
        pendingEmail = nil
        pendingPassword = nil
        pendingPassphrase = nil
        pendingRemember = false
    }

    private func performLogin(code: String) async {
        guard let client else {
            errorMessage = Self.missingEngineMessage
            return
        }
        guard let email = pendingEmail, let password = pendingPassword else {
            errorMessage = "登录信息已失效，请重新登录。"
            twoFactorRequired = false
            return
        }

        isBusy = true
        busyTitle = code.isEmpty ? "正在登录 Apple 账号…" : "正在验证双重认证…"
        defer { isBusy = false }

        let passphrase = pendingPassphrase ?? ""
        do {
            let result = try await client.login(
                email: email,
                password: password,
                code: code,
                passphrase: passphrase
            )
            if result.exitCode == 0 {
                if pendingRemember && !passphrase.isEmpty { KeychainStore.save(passphrase) }
                appendLog("Apple 账号登录成功：\(email)")
                showLogin = false
                twoFactorRequired = false
                clearPendingCredentials()
                await checkAuth()
            } else if code.isEmpty && IpatoolClient.needsTwoFactor(result) {
                twoFactorRequired = true
                showLogin = false
                errorMessage = nil
                appendLog("账号需要双重认证，请输入验证码。")
            } else {
                let detail = client.errorMessage(from: result)
                errorMessage = "登录失败：\(detail)"
                appendLog("登录失败：\(detail)")
            }
        } catch {
            errorMessage = "登录失败：\(error)"
            appendLog("登录失败：\(error)")
        }
    }

    func logout() async {
        guard let client else {
            errorMessage = Self.missingEngineMessage
            return
        }
        let result = try? await client.logout()
        if let result, result.exitCode == 0 {
            KeychainStore.delete()
            appendLog("已退出 Apple 账号。")
            await checkAuth()
        } else {
            errorMessage = "退出失败：\(client.errorMessage(from: result))"
        }
    }

    static let missingEngineMessage = """
    未找到下载引擎 ipatool-cpp-arm64。
    请使用 ./build_app.sh 重新构建应用，或设置环境变量 \(IpatoolLocator.environmentKey) 指向可执行文件。
    """
}
