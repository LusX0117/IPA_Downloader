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

    func login(email: String, password: String, code: String, passphrase: String, remember: Bool) async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "请填写邮箱和密码。"
            return
        }
        guard let client else {
            errorMessage = Self.missingEngineMessage
            return
        }

        isBusy = true
        busyTitle = "正在登录 Apple 账号…"
        defer { isBusy = false }

        let result = try? await client.login(email: email, password: password, code: code, passphrase: passphrase)
        if let result, result.exitCode == 0 {
            if remember && !passphrase.isEmpty { KeychainStore.save(passphrase) }
            appendLog("Apple 账号登录成功：\(email)")
            showLogin = false
            await checkAuth()
        } else {
            let detail = client.errorMessage(from: result)
            errorMessage = "登录失败：\(detail)"
            appendLog("登录失败：\(detail)")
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
