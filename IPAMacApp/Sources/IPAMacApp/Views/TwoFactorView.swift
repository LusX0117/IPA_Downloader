import SwiftUI

@MainActor
struct TwoFactorView: View {
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @FocusState private var codeFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ModalHeader(
                systemImage: "shield.checkered",
                title: "需要双重认证验证码",
                subtitle: "请输入 Apple ID 发送至受信任设备的验证码。"
            )

            VStack(alignment: .leading, spacing: 8) {
                Text("验证码")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    Image(systemName: "number")
                        .foregroundStyle(AppTheme.brandStart)
                    TextField("6 位数字", text: $code)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .focused($codeFocused)
                        .disabled(state.isBusy)
                        .onSubmit { Task { await submit() } }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusSmall, style: .continuous)
                        .fill(AppTheme.canvas)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.radiusSmall, style: .continuous)
                        .stroke(AppTheme.brandStart.opacity(0.35), lineWidth: 1)
                )
                Text("验证码由 Apple 发送，仅用于本次登录验证。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            HStack {
                Button("取消") {
                    state.cancelTwoFactor()
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .disabled(state.isBusy)

                Spacer()

                Button {
                    Task { await submit() }
                } label: {
                    Label("验证并登录", systemImage: "checkmark")
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.brandStart)
                .disabled(code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || state.isBusy)
            }
        }
        .padding(24)
        .frame(width: 430)
        .onAppear { codeFocused = true }
    }

    private func submit() async {
        await state.submitTwoFactor(code: code.trimmingCharacters(in: .whitespacesAndNewlines))
        if !state.twoFactorRequired { dismiss() }
    }
}
