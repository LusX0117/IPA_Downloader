import SwiftUI

@MainActor
struct AccountBar: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 12) {
            if state.isCheckingAuth {
                ProgressView().controlSize(.small)
                Text("正在检查 Apple 账号登录状态…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            } else if let account = state.account {
                AccountAvatar(name: account.displayName)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(account.displayName)
                            .font(.subheadline.weight(.semibold))
                        StatusTag(text: "已登录", systemImage: "checkmark", color: AppTheme.success)
                    }
                    Text(account.email ?? "Apple 账号已连接")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if let storefront = account.storefront {
                    StatusTag(text: "商店 \(storefront)", systemImage: "storefront", color: AppTheme.info)
                }
                Button("退出") { Task { await state.logout() } }
                    .controlSize(.small)
            } else {
                AccountAvatar(name: "?", inactive: true)

                VStack(alignment: .leading, spacing: 3) {
                    Text("尚未登录 Apple 账号")
                        .font(.subheadline.weight(.semibold))
                    Text("登录后即可搜索和下载应用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                Button {
                    state.showLogin = true
                } label: {
                    Label("登录账号", systemImage: "person.crop.circle.badge.plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(AppTheme.brandStart)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .appCard()
    }
}

@MainActor
private struct AccountAvatar: View {
    let name: String
    var inactive: Bool = false

    private var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "?" : String(trimmed.prefix(1)).uppercased()
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(inactive ? AnyShapeStyle(AppTheme.surface) : AnyShapeStyle(AppTheme.brandGradient))
            Text(initial)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(inactive ? Color.secondary : Color.white)
        }
        .frame(width: 40, height: 40)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(inactive ? AppTheme.border : Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}
