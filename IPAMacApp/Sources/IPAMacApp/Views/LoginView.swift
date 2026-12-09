import SwiftUI

@MainActor
struct LoginView: View {
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var code = ""
    @State private var passphrase = ""
    @State private var remember = true

    var body: some View {
        VStack(spacing: 16) {
            Text("登录 Apple 账号").font(.headline)
            Form {
                TextField("Apple ID 邮箱", text: $email)
                SecureField("密码", text: $password)
                TextField("双重认证验证码（可选）", text: $code)
                SecureField("Keychain 口令（可选）", text: $passphrase)
                Toggle("把口令存到本机钥匙串", isOn: $remember)
            }
            .formStyle(.grouped)

            HStack {
                Button("取消") { dismiss() }
                Button("登录") {
                    Task {
                        await state.login(
                            email: email,
                            password: password,
                            code: code,
                            passphrase: passphrase,
                            remember: remember
                        )
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(email.isEmpty || password.isEmpty || state.isBusy)
            }
        }
        .padding(24)
        .frame(width: 460)
    }
}
