import SwiftUI

@MainActor
struct LoginView: View {
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var passphrase = ""
    @State private var remember = true

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ModalHeader(
                systemImage: "person.crop.circle.badge.checkmark",
                title: "登录 Apple 账号",
                subtitle: "若账号开启双重认证，下一步会单独弹窗询问验证码。"
            )

            formCard

            HStack {
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button {
                    Task {
                        await state.login(
                            email: email,
                            password: password,
                            passphrase: passphrase,
                            remember: remember
                        )
                    }
                } label: {
                    Label("登录", systemImage: "arrow.right")
                        .frame(minWidth: 70)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.brandStart)
                .disabled(email.isEmpty || password.isEmpty || state.isBusy)
            }
        }
        .padding(24)
        .frame(width: 470)
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            field(title: "Apple ID 邮箱", systemImage: "envelope") {
                TextField("name@example.com", text: $email)
                    .textFieldStyle(.plain)
            }
            field(title: "密码", systemImage: "lock") {
                SecureField("Apple ID 密码", text: $password)
                    .textFieldStyle(.plain)
            }
            field(title: "Keychain 口令（可选）", systemImage: "key") {
                SecureField("用于访问下载钥匙串", text: $passphrase)
                    .textFieldStyle(.plain)
            }

            Divider().overlay(AppTheme.hairline)

            Toggle("把口令存到本机钥匙串", isOn: $remember)
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.caption)
        }
        .padding(AppTheme.pad)
        .appCard(radius: AppTheme.radiusSmall)
    }

    private func field<Content: View>(title: String, systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusTiny, style: .continuous)
                        .fill(AppTheme.canvas)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.radiusTiny, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
        }
    }
}
